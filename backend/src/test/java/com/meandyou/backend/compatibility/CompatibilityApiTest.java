package com.meandyou.backend.compatibility;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.meandyou.backend.IntegrationTest;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

@IntegrationTest
class CompatibilityApiTest {

    private static final String URL = "/api/v1/relationships";

    @Autowired
    WebApplicationContext context;

    @Autowired
    JdbcTemplate jdbc;

    MockMvc mvc;
    String email;
    String me;

    @BeforeEach
    void setUp() throws Exception {
        mvc = MockMvcBuilders.webAppContextSetup(context).apply(springSecurity()).build();
        email = newEmail();
        me = signup(email, "\"ENFP\"");
    }

    private static String newEmail() {
        return "compat-" + UUID.randomUUID() + "@example.com";
    }

    private String signup(String email, String mbtiJson) throws Exception {
        String res = mvc.perform(post("/api/v1/auth/signup").contentType(MediaType.APPLICATION_JSON).content("""
                        {"email":"%s","password":"password1","nickname":"종호","mbti":%s}
                        """.formatted(email, mbtiJson)))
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

    private static String relationJson(String mbti) {
        return """
                {"nickname":"상대","type":"FRIEND","mbti":"%s"}
                """.formatted(mbti);
    }

    private Integer relation(String token, String mbti) throws Exception {
        String res = call(post(URL), token, relationJson(mbti))
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
        return JsonPath.read(res, "$.id");
    }

    private ResultActions open(String token, Integer id) throws Exception {
        return call(post(URL + "/" + id + "/compatibility"), token, null);
    }

    private void expectLimitReached(ResultActions result) throws Exception {
        result.andExpect(status().isTooManyRequests()).andExpect(jsonPath("$.code").value("COMPAT_LIMIT_REACHED"));
    }

    private void premiumUntil(String until) {
        assertThat(jdbc.update("update members set premium_until = ? where email = ?", until, email)).isOne();
    }

    @Test
    void 무료는_하루_1개만_새로_볼_수_있다() throws Exception {
        Integer first = relation(me, "ISFJ");
        Integer second = relation(me, "INFP");

        open(me, first)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.myMbti").value("ENFP"))
                .andExpect(jsonPath("$.otherMbti").value("ISFJ"))
                .andExpect(jsonPath("$.compatibility.score").value(60))
                .andExpect(jsonPath("$.compatibility.tier").value("GOLD"))
                .andExpect(jsonPath("$.compatibility.axes.length()").value(4))
                .andExpect(jsonPath("$.usage.left").value(0));

        expectLimitReached(open(me, second));
    }

    @Test
    void 이미_본_궁합은_횟수_없이_다시_보고_목록에도_나온다() throws Exception {
        Integer seen = relation(me, "ISFJ");
        relation(me, "INFP");
        open(me, seen).andExpect(status().isOk());

        open(me, seen).andExpect(status().isOk()).andExpect(jsonPath("$.usage.used").value(1));

        call(get(URL), me, null)
                .andExpect(jsonPath("$[0].compatibility.score").value(60))
                .andExpect(jsonPath("$[0].compatibility.tier").value("GOLD"))
                .andExpect(jsonPath("$[1].compatibility").isEmpty());
    }

    @Test
    void 날짜가_바뀌면_다시_볼_수_있다() throws Exception {
        open(me, relation(me, "ISFJ")).andExpect(status().isOk());
        Integer next = relation(me, "INFP");
        expectLimitReached(open(me, next));

        jdbc.update("""
                update compat_views set viewed_on = date_sub(viewed_on, interval 1 day)
                where member_id = (select id from members where email = ?)
                """, email);

        open(me, next).andExpect(status().isOk());
    }

    @Test
    void 하루는_한국_시간_자정에_바뀐다() {
        assertThat(CompatibilityService.today(at("2026-12-22T14:59:59Z"))).isEqualTo(LocalDate.of(2026, 12, 22));
        assertThat(CompatibilityService.today(at("2026-12-22T15:00:00Z"))).isEqualTo(LocalDate.of(2026, 12, 23));
    }

    private static Clock at(String instant) {
        return Clock.fixed(Instant.parse(instant), ZoneOffset.UTC);
    }

    @Test
    void 프리미엄은_하루_20개까지_볼_수_있다() throws Exception {
        premiumUntil("2099-01-01 00:00:00");
        for (int i = 0; i < 20; i++) {
            open(me, relation(me, "ISFJ")).andExpect(status().isOk());
        }
        call(get("/api/v1/compatibility/usage"), me, null)
                .andExpect(jsonPath("$.perDay").value(20))
                .andExpect(jsonPath("$.left").value(0));
        expectLimitReached(open(me, relation(me, "ISFJ")));
    }

    @Test
    void 프리미엄이_끝나면_무료_한도로_돌아간다() throws Exception {
        premiumUntil("2020-01-01 00:00:00");
        call(get("/api/v1/compatibility/usage"), me, null)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.perDay").value(1))
                .andExpect(jsonPath("$.left").value(1));
    }

    @Test
    void 관계를_고치거나_지워도_횟수는_돌아오지_않는다() throws Exception {
        Integer id = relation(me, "ISFJ");
        open(me, id).andExpect(status().isOk());

        call(put(URL + "/" + id), me, relationJson("INTJ"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.compatibility").isEmpty());
        expectLimitReached(open(me, id));

        call(delete(URL + "/" + id), me, null).andExpect(status().isNoContent());
        expectLimitReached(open(me, relation(me, "ISFJ")));
    }

    @Test
    void 내_MBTI를_바꾸면_새_궁합으로_센다() throws Exception {
        Integer id = relation(me, "ISFJ");
        open(me, id).andExpect(status().isOk());

        call(patch("/api/v1/members/me/mbti"), me, "{\"mbti\":\"ISTJ\"}").andExpect(status().isOk());

        expectLimitReached(open(me, id));
    }

    @Test
    void 동시에_눌러도_한도를_넘지_않는다() throws Exception {
        List<Integer> ids = new ArrayList<>();
        for (int i = 0; i < 8; i++) {
            ids.add(relation(me, "ISFJ"));
        }
        List<Callable<Integer>> calls = ids.stream()
                .<Callable<Integer>>map(id -> () -> open(me, id).andReturn().getResponse().getStatus())
                .toList();

        List<Integer> statuses = new ArrayList<>();
        try (ExecutorService pool = Executors.newFixedThreadPool(8)) {
            for (Future<Integer> f : pool.invokeAll(calls)) {
                statuses.add(f.get());
            }
        }

        assertThat(statuses).filteredOn(s -> s == 200).hasSize(1);
        assertThat(statuses).filteredOn(s -> s == 429).hasSize(7);
    }

    @Test
    void 내_MBTI가_없으면_409_남의_관계면_404_토큰이_없으면_401() throws Exception {
        String noMbti = signup(newEmail(), "null");
        open(noMbti, relation(noMbti, "ISFJ"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("MY_MBTI_REQUIRED"));

        Integer mine = relation(me, "ISFJ");
        open(noMbti, mine)
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("RELATIONSHIP_NOT_FOUND"));

        mvc.perform(post(URL + "/" + mine + "/compatibility")).andExpect(status().isUnauthorized());
    }
}
