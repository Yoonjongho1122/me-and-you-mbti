package com.meandyou.backend.subscription.client;

import java.time.DateTimeException;
import java.time.Instant;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestClientResponseException;
import tools.jackson.databind.JsonNode;

/** RevenueCat REST API v1의 GET /v1/subscribers/{app_user_id} 호출. */
public class RevenueCatClient implements SubscriptionClient {

    private static final Logger log = LoggerFactory.getLogger(RevenueCatClient.class);

    /** 만료가 없는 권한(운영자가 준 평생 이용권 등). */
    static final Instant FOREVER = Instant.parse("9999-01-01T00:00:00Z");

    private final RestClient http;
    private final String apiKey;
    private final String entitlement;
    private final boolean allowTestStore;

    public RevenueCatClient(RestClient http, String apiKey, String entitlement, boolean allowTestStore) {
        this.http = http;
        this.apiKey = apiKey;
        this.entitlement = entitlement;
        this.allowTestStore = allowTestStore;
    }

    @Override
    public SubscriptionState fetch(String appUserId) {
        try {
            JsonNode body = http.get()
                    .uri("/v1/subscribers/{id}", appUserId)
                    .header("Authorization", "Bearer " + apiKey)
                    .retrieve()
                    .body(JsonNode.class);
            // 형식이 다른 응답을 "구독 없음"으로 읽으면 돈 낸 회원의 프리미엄이 꺼진다.
            if (body == null || !body.path("request_date_ms").isNumber()
                    || !body.path("subscriber").path("entitlements").isObject()) {
                log.warn("RevenueCat 응답 형식이 예상과 다름");
                throw SubscriptionClient.unavailable();
            }
            return new SubscriptionState(
                    premiumUntil(body.path("subscriber")), Instant.ofEpochMilli(body.path("request_date_ms").asLong()));
        } catch (RestClientResponseException e) {
            log.warn("RevenueCat 호출 실패: status={}", e.getStatusCode().value());
            throw SubscriptionClient.unavailable();
        } catch (RestClientException | DateTimeException e) {
            log.warn("RevenueCat 호출 실패: {}", e.getClass().getSimpleName());
            throw SubscriptionClient.unavailable();
        }
    }

    private Instant premiumUntil(JsonNode subscriber) {
        JsonNode premium = subscriber.path("entitlements").path(entitlement);
        if (!premium.isObject()) {
            return null;
        }
        String store = subscriber.path("subscriptions")
                .path(premium.path("product_identifier").asString(""))
                .path("store").asString("");
        if (store.equalsIgnoreCase("test_store") && !allowTestStore) {
            log.warn("Test Store 구매를 무시함");
            return null;
        }
        Instant expires = date(premium, "expires_date");
        if (expires == null) {
            return FOREVER;
        }
        // 카드 결제가 실패해도 스토어가 준 유예 기간에는 계속 쓸 수 있다.
        Instant grace = date(premium, "grace_period_expires_date");
        return grace != null && grace.isAfter(expires) ? grace : expires;
    }

    private static Instant date(JsonNode node, String field) {
        JsonNode value = node.path(field);
        return value.isString() ? Instant.parse(value.asString()) : null;
    }
}
