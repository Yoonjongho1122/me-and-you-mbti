package com.meandyou.backend.subscription.service;

import com.meandyou.backend.common.ApiException;
import com.meandyou.backend.config.RevenueCatProperties;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.time.Clock;
import java.time.Duration;
import java.util.HexFormat;
import java.util.LinkedHashSet;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * RevenueCat 알림 처리. 서명을 확인하고, 알림에 나온 회원의 구독 상태를 다시 조회한다.
 * 상태를 통째로 다시 읽으므로 같은 알림이 두 번 오거나 순서가 바뀌어도 결과가 같다.
 */
@Service
public class RevenueCatWebhookService {

    private static final Logger log = LoggerFactory.getLogger(RevenueCatWebhookService.class);

    private static final Pattern SIGNATURE = Pattern.compile("t=(\\d{1,12}),v1=([0-9a-f]{64})");
    private static final Duration TOLERANCE = Duration.ofMinutes(5);

    private final SubscriptionService subscriptions;
    private final RevenueCatProperties props;
    private final JsonMapper json;
    private final Clock clock;

    public RevenueCatWebhookService(
            SubscriptionService subscriptions, RevenueCatProperties props, JsonMapper json, Clock clock) {
        this.subscriptions = subscriptions;
        this.props = props;
        this.json = json;
        this.clock = clock;
    }

    /** 실패하면 예외를 던진다. 200이 아니면 RevenueCat이 나중에 다시 보낸다. */
    public void handle(String signature, byte[] body) {
        if (!verified(signature, body)) {
            throw new ApiException(HttpStatus.UNAUTHORIZED, "INVALID_SIGNATURE", "서명이 맞지 않아요");
        }
        JsonNode event = parse(body).path("event");
        log.info("RevenueCat 알림: type={}, id={}", event.path("type").asString(""), event.path("id").asString(""));
        subscriptions.syncAll(appUserIds(event));
    }

    /** 헤더 형식은 t=초,v1=HMAC-SHA256("초.본문"). 오래된 요청을 다시 보내는 공격을 막으려고 시각도 본다. */
    private boolean verified(String signature, byte[] body) {
        String secret = props.webhookSecret();
        if (secret == null || secret.isBlank()) {
            log.warn("REVENUECAT_WEBHOOK_SECRET이 없어서 알림을 거절함");
            return false;
        }
        Matcher m = SIGNATURE.matcher(signature == null ? "" : signature);
        if (!m.matches()) {
            return false;
        }
        long age = Math.abs(clock.instant().getEpochSecond() - Long.parseLong(m.group(1)));
        return age <= TOLERANCE.toSeconds()
                && MessageDigest.isEqual(hmac(secret, m.group(1), body), HexFormat.of().parseHex(m.group(2)));
    }

    private static byte[] hmac(String secret, String timestamp, byte[] body) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
            mac.update((timestamp + ".").getBytes(StandardCharsets.UTF_8));
            return mac.doFinal(body);
        } catch (GeneralSecurityException e) {
            throw new IllegalStateException(e);
        }
    }

    private JsonNode parse(byte[] body) {
        try {
            return json.readTree(body);
        } catch (JacksonException e) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_INPUT", "요청 형식을 확인해 주세요");
        }
    }

    /** 구독이 다른 계정으로 옮겨지면(TRANSFER) 양쪽 회원을 모두 다시 확인한다. */
    private static Set<String> appUserIds(JsonNode event) {
        Set<String> ids = new LinkedHashSet<>();
        for (String field : new String[] {
            "app_user_id", "original_app_user_id", "aliases", "transferred_from", "transferred_to"
        }) {
            JsonNode value = event.path(field);
            if (value.isString()) {
                ids.add(value.asString());
            } else if (value.isArray()) {
                value.forEach(id -> ids.add(id.asString("")));
            }
        }
        return ids;
    }
}
