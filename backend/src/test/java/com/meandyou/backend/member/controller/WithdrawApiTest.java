package com.meandyou.backend.member.controller;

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
class WithdrawApiTest {

    private static final String RELATION = "{\"nickname\":\"썸남\",\"type\":\"LOVE\",\"mbti\":\"ISFJ\"}";

    @Autowired
    WebApplicationContext context;

    @Autowired
    JdbcTemplate jdbc;

    MockMvc mvc;

    @BeforeEach
    void setUp() {
        mvc = MockMvcBuilders.webAppContextSetup(context).apply(springSecurity()).build();
    }

    private record Session(String email, Integer id, String access, String refresh) {
    }

    private ResultActions postJson(String url, String token, String json) throws Exception {
        var request = post(url).contentType(MediaType.APPLICATION_JSON).content(json);
        if (token != null) {
            request.header("Authorization", "Bearer " + token);
        }
        return mvc.perform(request);
    }

    private Session signup(String email) throws Exception {
        String res = postJson("/api/v1/auth/signup", null, """
                {"email":"%s","password":"password1","nickname":"종호","mbti":"ENFP"}
                """.formatted(email)).andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
        String access = JsonPath.read(res, "$.accessToken");
        String me = mvc.perform(get("/api/v1/members/me").header("Authorization", "Bearer " + access))
                .andReturn().getResponse().getContentAsString();
        return new Session(email, JsonPath.read(me, "$.id"), access, JsonPath.read(res, "$.refreshToken"));
    }

    /** 관계를 등록하고 궁합까지 봐서 모든 테이블에 기록을 남긴다. */
    private Session activeMember() throws Exception {
        Session s = signup("out-" + UUID.randomUUID() + "@example.com");
        String res = postJson("/api/v1/relationships", s.access, RELATION).andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        Integer relationId = JsonPath.read(res, "$.id");
        postJson("/api/v1/relationships/" + relationId + "/compatibility", s.access, "").andExpect(status().isOk());
        return s;
    }

    private ResultActions withdraw(Session s, String password) throws Exception {
        return postJson("/api/v1/members/me/withdraw", s.access, "{\"password\":\"" + password + "\"}");
    }

    private int rows(String table, Integer memberId) {
        String column = table.equals("members") ? "id" : "member_id";
        return jdbc.queryForObject(
                "select count(*) from " + table + " where " + column + " = ?", Integer.class, memberId);
    }

    @Test
    void 탈퇴하면_내_기록만_모두_지워진다() throws Exception {
        Session me = activeMember();
        Session other = activeMember();

        withdraw(me, "password1").andExpect(status().isNoContent());

        for (String table : new String[] {"members", "refresh_tokens", "relationships", "compat_views"}) {
            assertThat(rows(table, me.id)).as(table).isZero();
            assertThat(rows(table, other.id)).as(table + " (다른 회원)").isEqualTo(1);
        }
    }

    @Test
    void 비밀번호가_틀리면_403이고_아무것도_지우지_않는다() throws Exception {
        Session me = activeMember();

        withdraw(me, "wrongpass1").andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("WRONG_PASSWORD"));
        withdraw(me, "").andExpect(status().isBadRequest());

        assertThat(rows("members", me.id)).isEqualTo(1);
        assertThat(rows("relationships", me.id)).isEqualTo(1);
    }

    @Test
    void 탈퇴한_뒤에는_남은_토큰으로_아무것도_할_수_없다() throws Exception {
        Session me = activeMember();
        withdraw(me, "password1").andExpect(status().isNoContent());

        mvc.perform(get("/api/v1/members/me").header("Authorization", "Bearer " + me.access))
                .andExpect(status().isUnauthorized());
        postJson("/api/v1/relationships", me.access, RELATION).andExpect(status().isUnauthorized());
        withdraw(me, "password1").andExpect(status().isUnauthorized());
        postJson("/api/v1/auth/refresh", null, "{\"refreshToken\":\"" + me.refresh + "\"}")
                .andExpect(status().isUnauthorized());
        postJson("/api/v1/auth/login", null, "{\"email\":\"" + me.email + "\",\"password\":\"password1\"}")
                .andExpect(status().isUnauthorized());
    }

    @Test
    void 같은_이메일로_다시_가입하면_빈_계정으로_시작한다() throws Exception {
        Session me = activeMember();
        withdraw(me, "password1").andExpect(status().isNoContent());

        Session again = signup(me.email);

        assertThat(again.id).isNotEqualTo(me.id);
        assertThat(rows("relationships", again.id)).isZero();
    }
}
