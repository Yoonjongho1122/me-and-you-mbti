package com.meandyou.backend.subscription.client;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatExceptionOfType;

import com.meandyou.backend.common.ApiException;
import com.sun.net.httpserver.HttpServer;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.web.client.RestClient;

/** 진짜 RevenueCat 대신 로컬 HTTP 서버로 공식 문서의 응답 형식을 확인한다. */
class RevenueCatClientTest {

    private HttpServer server;
    private RestClient http;

    private int status = 200;
    private String response = "";
    private String receivedUri;
    private String receivedAuth;

    @BeforeEach
    void setUp() throws Exception {
        server = HttpServer.create(new InetSocketAddress(InetAddress.getLoopbackAddress(), 0), 0);
        server.createContext("/", exchange -> {
            receivedUri = exchange.getRequestURI().toString();
            receivedAuth = exchange.getRequestHeaders().getFirst("Authorization");
            byte[] bytes = response.getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().add("Content-Type", "application/json");
            exchange.sendResponseHeaders(status, bytes.length);
            exchange.getResponseBody().write(bytes);
            exchange.close();
        });
        server.start();
        http = RestClient.create("http://127.0.0.1:" + server.getAddress().getPort());
    }

    @AfterEach
    void tearDown() {
        server.stop(0);
    }

    private SubscriptionState fetch(boolean allowTestStore) {
        return new RevenueCatClient(http, "sk_test", "premium", allowTestStore).fetch("user-1");
    }

    private static String subscriber(String expires, String grace, String store) {
        return """
                {"request_date":"2027-01-01T00:00:00Z","request_date_ms":1798761600000,"subscriber":{
                  "entitlements":{"premium":{"expires_date":%s,"grace_period_expires_date":%s,
                    "product_identifier":"monthly","purchase_date":"2027-01-01T00:00:00Z"}},
                  "subscriptions":{"monthly":{"expires_date":%s,"is_sandbox":true,"store":"%s"}}}}
                """.formatted(expires, grace, expires, store);
    }

    @Test
    void 만료_시각과_조회_시각을_읽는다() {
        response = subscriber("\"2027-02-01T00:00:00Z\"", "null", "app_store");

        assertThat(fetch(false)).isEqualTo(new SubscriptionState(
                Instant.parse("2027-02-01T00:00:00Z"), Instant.parse("2027-01-01T00:00:00Z")));
        assertThat(receivedUri).isEqualTo("/v1/subscribers/user-1");
        assertThat(receivedAuth).isEqualTo("Bearer sk_test");
    }

    @Test
    void 유예_기간이_있으면_유예가_끝날_때까지() {
        response = subscriber("\"2027-02-01T00:00:00Z\"", "\"2027-02-07T00:00:00Z\"", "app_store");
        assertThat(fetch(false).premiumUntil()).isEqualTo("2027-02-07T00:00:00Z");
    }

    @Test
    void 만료가_없는_권한은_계속_프리미엄() {
        response = subscriber("null", "null", "promotional");
        assertThat(fetch(false).premiumUntil()).isEqualTo(RevenueCatClient.FOREVER);
    }

    @Test
    void 처음_보는_회원은_201이고_구독이_없다() {
        status = 201;
        response = "{\"request_date_ms\":1798761600000,\"subscriber\":{\"entitlements\":{},\"subscriptions\":{}}}";
        assertThat(fetch(false).premiumUntil()).isNull();
    }

    @Test
    void 가짜_결제는_허용했을_때만_인정한다() {
        response = subscriber("\"2027-02-01T00:00:00Z\"", "null", "test_store");
        assertThat(fetch(false).premiumUntil()).isNull();
        assertThat(fetch(true).premiumUntil()).isEqualTo("2027-02-01T00:00:00Z");
    }

    @Test
    void 오류나_이상한_응답은_구독_없음이_아니라_실패다() {
        for (String body : new String[] {"{}", "{\"request_date_ms\":1,\"subscriber\":{}}", "깨진 응답",
            subscriber("\"내일\"", "null", "app_store")}) {
            response = body;
            assertThatExceptionOfType(ApiException.class).as(body).isThrownBy(() -> fetch(false));
        }
        status = 401;
        response = "{\"code\":7225,\"message\":\"Invalid API Key.\"}";
        assertThatExceptionOfType(ApiException.class).isThrownBy(() -> fetch(false))
                .satisfies(e -> assertThat(e.getCode()).isEqualTo("SUBSCRIPTION_UNAVAILABLE"));
    }
}
