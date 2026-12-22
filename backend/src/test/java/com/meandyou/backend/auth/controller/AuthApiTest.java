package com.meandyou.backend.auth.controller;

import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.meandyou.backend.IntegrationTest;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

@IntegrationTest
class AuthApiTest {

    @Autowired
    WebApplicationContext context;

    MockMvc mvc;
    String email;

    @BeforeEach
    void setUp() {
        mvc = MockMvcBuilders.webAppContextSetup(context).apply(springSecurity()).build();
        email = "user-" + UUID.randomUUID() + "@example.com";
    }

    private ResultActions postJson(String url, String json) throws Exception {
        return mvc.perform(post(url).contentType(MediaType.APPLICATION_JSON).content(json));
    }

    private String signupJson(String email) {
        return """
                {"email":"%s","password":"password1","nickname":"종호","mbti":"ENFP"}
                """.formatted(email);
    }

    private String body(ResultActions r) throws Exception {
        return r.andReturn().getResponse().getContentAsString();
    }

    @Test
    void 회원가입하면_토큰을_받고_내_정보를_볼_수_있다() throws Exception {
        String res = body(postJson("/api/v1/auth/signup", signupJson(email))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.accessToken").isString())
                .andExpect(jsonPath("$.refreshToken").isString())
                .andExpect(jsonPath("$.expiresIn").value(1800)));
        String access = JsonPath.read(res, "$.accessToken");

        mvc.perform(get("/api/v1/members/me").header("Authorization", "Bearer " + access))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.email").value(email))
                .andExpect(jsonPath("$.nickname").value("종호"))
                .andExpect(jsonPath("$.mbti").value("ENFP"))
                .andExpect(jsonPath("$.premium").value(false));
    }

    @Test
    void 같은_이메일로_두_번_가입하면_409() throws Exception {
        postJson("/api/v1/auth/signup", signupJson(email)).andExpect(status().isCreated());
        postJson("/api/v1/auth/signup", signupJson(email.toUpperCase()))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("DUPLICATE_EMAIL"));
    }

    @Test
    void 비밀번호_규칙을_어기면_400() throws Exception {
        postJson("/api/v1/auth/signup", """
                {"email":"%s","password":"short","nickname":"종호"}
                """.formatted(email))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("INVALID_INPUT"));
    }

    @Test
    void 잘못된_MBTI면_400() throws Exception {
        postJson("/api/v1/auth/signup", """
                {"email":"%s","password":"password1","nickname":"종호","mbti":"ABCD"}
                """.formatted(email))
                .andExpect(status().isBadRequest());
    }

    @Test
    void 로그인_성공과_실패() throws Exception {
        postJson("/api/v1/auth/signup", signupJson(email)).andExpect(status().isCreated());

        postJson("/api/v1/auth/login", """
                {"email":"%s","password":"password1"}
                """.formatted(email))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.accessToken").isString());

        postJson("/api/v1/auth/login", """
                {"email":"%s","password":"wrongpass1"}
                """.formatted(email))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_CREDENTIALS"));

        postJson("/api/v1/auth/login", """
                {"email":"nobody-%s","password":"password1"}
                """.formatted(email))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_CREDENTIALS"));
    }

    @Test
    void 리프레시_토큰은_한_번만_쓸_수_있다() throws Exception {
        String res = body(postJson("/api/v1/auth/signup", signupJson(email)));
        String refresh = JsonPath.read(res, "$.refreshToken");
        String refreshJson = "{\"refreshToken\":\"" + refresh + "\"}";

        String rotated = body(postJson("/api/v1/auth/refresh", refreshJson).andExpect(status().isOk()));
        String newRefresh = JsonPath.read(rotated, "$.refreshToken");

        postJson("/api/v1/auth/refresh", refreshJson)
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_REFRESH_TOKEN"));

        postJson("/api/v1/auth/logout", "{\"refreshToken\":\"" + newRefresh + "\"}")
                .andExpect(status().isNoContent());
        postJson("/api/v1/auth/refresh", "{\"refreshToken\":\"" + newRefresh + "\"}")
                .andExpect(status().isUnauthorized());
    }

    @Test
    void 토큰_없이_내_정보를_보면_401() throws Exception {
        mvc.perform(get("/api/v1/members/me")).andExpect(status().isUnauthorized());
        mvc.perform(get("/api/v1/members/me").header("Authorization", "Bearer not-a-jwt"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void 내_MBTI를_바꿀_수_있다() throws Exception {
        String access = JsonPath.read(body(postJson("/api/v1/auth/signup", signupJson(email))), "$.accessToken");

        mvc.perform(patch("/api/v1/members/me/mbti")
                        .header("Authorization", "Bearer " + access)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"mbti\":\"ISTJ\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.mbti").value("ISTJ"));

        mvc.perform(patch("/api/v1/members/me/mbti")
                        .header("Authorization", "Bearer " + access)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"mbti\":\"istj\"}"))
                .andExpect(status().isBadRequest());
    }
}
