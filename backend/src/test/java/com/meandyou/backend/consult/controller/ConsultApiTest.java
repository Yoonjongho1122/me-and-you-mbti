package com.meandyou.backend.consult.controller;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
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
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

@IntegrationTest
class ConsultApiTest {

    @Autowired
    WebApplicationContext context;

    @Autowired
    JdbcTemplate jdbc;

    MockMvc mvc;
    String email;
    String me;
    Integer relationId;

    @BeforeEach
    void setUp() throws Exception {
        mvc = MockMvcBuilders.webAppContextSetup(context).apply(springSecurity()).build();
        email = newEmail();
        me = signup(email);
        relationId = JsonPath.read(postJson("/api/v1/relationships", me, """
                {"nickname":"썸남","type":"LOVE","mbti":"ISFJ"}
                """).andExpect(status().isCreated()).andReturn().getResponse().getContentAsString(), "$.id");
    }

    private static String newEmail() {
        return "consult-" + UUID.randomUUID() + "@example.com";
    }

    private String signup(String email) throws Exception {
        String res = mvc.perform(post("/api/v1/auth/signup").contentType(MediaType.APPLICATION_JSON).content("""
                        {"email":"%s","password":"password1","nickname":"종호","mbti":"ENFP"}
                        """.formatted(email)))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(res, "$.accessToken");
    }

    private ResultActions postJson(String url, String token, String json) throws Exception {
        return mvc.perform(post(url).header("Authorization", "Bearer " + token)
                .contentType(MediaType.APPLICATION_JSON).content(json));
    }

    private ResultActions consult(String token, String situation) throws Exception {
        return postJson("/api/v1/relationships/" + relationId + "/consultations", token,
                "{\"situation\":\"" + situation + "\"}");
    }

    private void premium(String email) {
        assertThat(jdbc.update("update members set premium_until = '2099-01-01' where email = ?", email)).isOne();
    }

    @Test
    void 무료는_상담할_수_없다() throws Exception {
        consult(me, "답장이 하루 넘게 없어요")
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("PREMIUM_REQUIRED"));
    }

    @Test
    void 프리미엄은_상황_정리와_답장_3개를_받는다() throws Exception {
        premium(email);
        mvc.perform(get("/api/v1/members/me").header("Authorization", "Bearer " + me))
                .andExpect(jsonPath("$.premium").value(true));
        consult(me, "답장이 하루 넘게 없어요")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.summary").isNotEmpty())
                .andExpect(jsonPath("$.otherSide").isNotEmpty())
                .andExpect(jsonPath("$.action").isNotEmpty())
                .andExpect(jsonPath("$.replies.length()").value(3));
    }

    @Test
    void 상황이_비었거나_1000자를_넘으면_400() throws Exception {
        premium(email);
        consult(me, " ").andExpect(status().isBadRequest()).andExpect(jsonPath("$.code").value("INVALID_INPUT"));
        consult(me, "가".repeat(1001)).andExpect(status().isBadRequest());
        consult(me, "가".repeat(1000)).andExpect(status().isOk());
    }

    @Test
    void 남의_관계로는_상담할_수_없고_토큰이_없으면_401() throws Exception {
        String otherEmail = newEmail();
        String other = signup(otherEmail);
        premium(otherEmail);
        consult(other, "상황")
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("RELATIONSHIP_NOT_FOUND"));

        mvc.perform(post("/api/v1/relationships/" + relationId + "/consultations")
                        .contentType(MediaType.APPLICATION_JSON).content("{\"situation\":\"상황\"}"))
                .andExpect(status().isUnauthorized());
    }
}
