package com.meandyou.backend.relationship.controller;

import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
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
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

@IntegrationTest
class RelationshipApiTest {

    private static final String URL = "/api/v1/relationships";

    @Autowired
    WebApplicationContext context;

    MockMvc mvc;
    String me;

    @BeforeEach
    void setUp() throws Exception {
        mvc = MockMvcBuilders.webAppContextSetup(context).apply(springSecurity()).build();
        me = signup();
    }

    /** 새 회원을 만들고 액세스 토큰을 돌려준다. */
    private String signup() throws Exception {
        String email = "rel-" + UUID.randomUUID() + "@example.com";
        String res = mvc.perform(post("/api/v1/auth/signup").contentType(MediaType.APPLICATION_JSON).content("""
                        {"email":"%s","password":"password1","nickname":"종호","mbti":"ENFP"}
                        """.formatted(email)))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(res, "$.accessToken");
    }

    private ResultActions call(MockHttpServletRequestBuilder req, String token, String json) throws Exception {
        req.header("Authorization", "Bearer " + token);
        if (json != null) {
            req.contentType(MediaType.APPLICATION_JSON).content(json);
        }
        return mvc.perform(req);
    }

    private Integer create(String token, String nickname, String type, String mbti) throws Exception {
        String res = call(post(URL), token, """
                {"nickname":"%s","type":"%s","mbti":"%s"}
                """.formatted(nickname, type, mbti))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(res, "$.id");
    }

    @Test
    void 관계를_등록하고_목록에서_볼_수_있다() throws Exception {
        create(me, "썸남", "LOVE", "ISFJ");
        create(me, "팀장님", "WORK", "ESTJ");

        call(get(URL), me, null)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2))
                .andExpect(jsonPath("$[0].nickname").value("썸남"))
                .andExpect(jsonPath("$[0].type").value("LOVE"))
                .andExpect(jsonPath("$[1].mbti").value("ESTJ"));
    }

    @Test
    void 관계를_수정하고_삭제할_수_있다() throws Exception {
        Integer id = create(me, "베프", "FRIEND", "INFP");

        call(put(URL + "/" + id), me, """
                {"nickname":"찐베프","type":"FRIEND","mbti":"INFJ"}
                """)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.nickname").value("찐베프"))
                .andExpect(jsonPath("$.mbti").value("INFJ"));

        call(delete(URL + "/" + id), me, null).andExpect(status().isNoContent());
        call(get(URL + "/" + id), me, null).andExpect(status().isNotFound());
    }

    @Test
    void 남의_관계는_보거나_고치거나_지울_수_없다() throws Exception {
        Integer id = create(me, "썸남", "LOVE", "ISFJ");
        String other = signup();

        call(get(URL), other, null).andExpect(jsonPath("$.length()").value(0));
        call(get(URL + "/" + id), other, null)
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("RELATIONSHIP_NOT_FOUND"));
        call(put(URL + "/" + id), other, """
                {"nickname":"해킹","type":"LOVE","mbti":"ISFJ"}
                """).andExpect(status().isNotFound());
        call(delete(URL + "/" + id), other, null).andExpect(status().isNotFound());

        call(get(URL + "/" + id), me, null)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.nickname").value("썸남"));
    }

    @Test
    void 입력값이_틀리면_400() throws Exception {
        call(post(URL), me, """
                {"nickname":"","type":"LOVE","mbti":"ISFJ"}
                """).andExpect(status().isBadRequest()).andExpect(jsonPath("$.code").value("INVALID_INPUT"));
        call(post(URL), me, """
                {"nickname":"열한글자넘는별명입니다요","type":"LOVE","mbti":"ISFJ"}
                """).andExpect(status().isBadRequest());
        call(post(URL), me, """
                {"nickname":"썸남","type":"ENEMY","mbti":"ISFJ"}
                """).andExpect(status().isBadRequest()).andExpect(jsonPath("$.code").value("INVALID_INPUT"));
        call(post(URL), me, """
                {"nickname":"썸남","type":"LOVE","mbti":"XXXX"}
                """).andExpect(status().isBadRequest());
        call(post(URL), me, """
                {"nickname":"썸남","mbti":"ISFJ"}
                """).andExpect(status().isBadRequest());
    }

    @Test
    void 토큰_없이_부르면_401() throws Exception {
        mvc.perform(get(URL)).andExpect(status().isUnauthorized());
    }
}
