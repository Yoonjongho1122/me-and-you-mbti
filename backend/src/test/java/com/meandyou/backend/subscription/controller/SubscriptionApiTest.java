package com.meandyou.backend.subscription.controller;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.meandyou.backend.FakeSubscriptionClient;
import com.meandyou.backend.IntegrationTest;
import com.meandyou.backend.subscription.client.SubscriptionState;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.util.HexFormat;
import java.util.UUID;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

@IntegrationTest
class SubscriptionApiTest {

    private static final String SECRET = "test-webhook-secret";

    @Autowired
    WebApplicationContext context;

    @Autowired
    FakeSubscriptionClient revenueCat;

    MockMvc mvc;
    Instant now;
    String token;
    String appUserId;

    @BeforeEach
    void setUp() throws Exception {
        mvc = MockMvcBuilders.webAppContextSetup(context).apply(springSecurity()).build();
        now = Instant.now();
        token = signup();
        appUserId = appUserId(token);
    }

    private String signup() throws Exception {
        String res = mvc.perform(post("/api/v1/auth/signup").contentType(MediaType.APPLICATION_JSON).content("""
                        {"email":"sub-%s@example.com","password":"password1","nickname":"종호","mbti":"ENFP"}
                        """.formatted(UUID.randomUUID())))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(res, "$.accessToken");
    }

    private ResultActions me(String token) throws Exception {
        return mvc.perform(get("/api/v1/members/me").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk());
    }

    private String appUserId(String token) throws Exception {
        return JsonPath.read(me(token).andReturn().getResponse().getContentAsString(), "$.appUserId");
    }

    private void expectPremium(String token, boolean premium) throws Exception {
        me(token).andExpect(jsonPath("$.premium").value(premium));
    }

    private ResultActions sync() throws Exception {
        return mvc.perform(post("/api/v1/subscription/sync").header("Authorization", "Bearer " + token));
    }

    private void subscribe(String id, Duration left, Instant asOf) {
        revenueCat.states.put(id, new SubscriptionState(now.plus(left), asOf));
    }

    private static String sign(Instant at, String body) throws Exception {
        Mac mac = Mac.getInstance("HmacSHA256");
        mac.init(new SecretKeySpec(SECRET.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
        byte[] hash = mac.doFinal((at.getEpochSecond() + "." + body).getBytes(StandardCharsets.UTF_8));
        return "t=" + at.getEpochSecond() + ",v1=" + HexFormat.of().formatHex(hash);
    }

    private ResultActions webhook(String signature, String body) throws Exception {
        var request = post("/api/v1/webhooks/revenuecat").contentType(MediaType.APPLICATION_JSON).content(body);
        if (signature != null) {
            request.header("X-RevenueCat-Webhook-Signature", signature);
        }
        return mvc.perform(request);
    }

    private static String event(String type, String appUserId) {
        return """
                {"api_version":"1.0","event":{"id":"e1","type":"%s","app_user_id":"%s",
                 "original_app_user_id":"%s","aliases":["$RCAnonymousID:1"]}}
                """.formatted(type, appUserId, appUserId);
    }

    @Test
    void 구매하고_동기화하면_바로_프리미엄이_된다() throws Exception {
        expectPremium(token, false);
        subscribe(appUserId, Duration.ofDays(30), now);

        sync().andExpect(status().isOk())
                .andExpect(jsonPath("$.premium").value(true))
                .andExpect(jsonPath("$.premiumUntil").exists());
        expectPremium(token, true);
    }

    @Test
    void 조회에_실패하면_503이고_기존_프리미엄은_그대로다() throws Exception {
        subscribe(appUserId, Duration.ofDays(30), now);
        sync().andExpect(status().isOk());
        revenueCat.states.remove(appUserId);

        sync().andExpect(status().isServiceUnavailable())
                .andExpect(jsonPath("$.code").value("SUBSCRIPTION_UNAVAILABLE"));
        expectPremium(token, true);
    }

    @Test
    void 늦게_도착한_옛_조회_결과는_새_결과를_덮지_못한다() throws Exception {
        subscribe(appUserId, Duration.ofDays(30), now);
        sync();
        revenueCat.states.put(appUserId, new SubscriptionState(null, now.minusSeconds(10)));
        sync().andExpect(jsonPath("$.premium").value(true));

        revenueCat.states.put(appUserId, new SubscriptionState(null, now.plusSeconds(10)));
        sync().andExpect(jsonPath("$.premium").value(false));
    }

    @Test
    void 알림이_오면_프리미엄을_켜고_끈다() throws Exception {
        subscribe(appUserId, Duration.ofDays(30), now);
        String purchase = event("INITIAL_PURCHASE", appUserId);
        webhook(sign(now, purchase), purchase).andExpect(status().isOk());
        expectPremium(token, true);

        subscribe(appUserId, Duration.ofSeconds(-1), now.plusSeconds(1));
        String expiration = event("EXPIRATION", appUserId);
        webhook(sign(now, expiration), expiration).andExpect(status().isOk());
        expectPremium(token, false);
    }

    @Test
    void 알림_내용이_아니라_조회한_상태를_따른다() throws Exception {
        revenueCat.states.put(appUserId, new SubscriptionState(null, now));
        String body = event("INITIAL_PURCHASE", appUserId);
        webhook(sign(now, body), body).andExpect(status().isOk());
        expectPremium(token, false);
    }

    @Test
    void 구독이_다른_계정으로_옮겨지면_양쪽을_바꾼다() throws Exception {
        String otherToken = signup();
        String other = appUserId(otherToken);
        subscribe(appUserId, Duration.ofDays(30), now);
        sync();

        revenueCat.states.put(appUserId, new SubscriptionState(null, now.plusSeconds(1)));
        subscribe(other, Duration.ofDays(30), now.plusSeconds(1));
        String body = """
                {"event":{"id":"e2","type":"TRANSFER","transferred_from":["%s"],"transferred_to":["%s"]}}
                """.formatted(appUserId, other);
        webhook(sign(now, body), body).andExpect(status().isOk());

        expectPremium(token, false);
        expectPremium(otherToken, true);
    }

    @Test
    void 서명이_없거나_틀리거나_오래되면_거절한다() throws Exception {
        subscribe(appUserId, Duration.ofDays(30), now);
        String body = event("INITIAL_PURCHASE", appUserId);
        String[] bad = {
            null, "", "t=1,v1=zz", sign(now, body + " "), sign(now.minusSeconds(600), body), sign(now.plusSeconds(600), body)
        };
        for (String signature : bad) {
            webhook(signature, body).andExpect(status().isUnauthorized())
                    .andExpect(jsonPath("$.code").value("INVALID_SIGNATURE"));
        }
        expectPremium(token, false);
    }

    @Test
    void 모르는_회원과_시험_알림은_200이고_조회_실패는_503이라_다시_온다() throws Exception {
        String unknown = event("RENEWAL", "someone-else");
        webhook(sign(now, unknown), unknown).andExpect(status().isOk());
        String test = "{\"event\":{\"type\":\"TEST\",\"id\":\"e3\"}}";
        webhook(sign(now, test), test).andExpect(status().isOk());

        String body = event("RENEWAL", appUserId);
        webhook(sign(now, body), body).andExpect(status().isServiceUnavailable());
        String broken = "{";
        webhook(sign(now, broken), broken).andExpect(status().isBadRequest());
    }

    @Test
    void 결제용_ID는_회원마다_다르고_로그인_없이는_동기화할_수_없다() throws Exception {
        assertThat(appUserId(signup())).isNotEqualTo(appUserId);
        mvc.perform(post("/api/v1/subscription/sync")).andExpect(status().isUnauthorized());
    }
}
