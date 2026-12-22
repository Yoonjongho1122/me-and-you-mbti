package com.meandyou.backend.consult.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatExceptionOfType;
import static org.mockito.BDDMockito.given;
import static org.mockito.Mockito.mock;

import com.meandyou.backend.common.ApiException;
import com.meandyou.backend.consult.client.LlmClient;
import com.meandyou.backend.consult.client.LlmException;
import com.meandyou.backend.consult.client.LlmException.Reason;
import com.meandyou.backend.member.domain.Member;
import com.meandyou.backend.member.repository.MemberRepository;
import com.meandyou.backend.relationship.domain.RelationType;
import com.meandyou.backend.relationship.domain.Relationship;
import com.meandyou.backend.relationship.repository.RelationshipRepository;
import java.time.Clock;
import java.time.Instant;
import java.util.Optional;
import java.util.concurrent.atomic.AtomicReference;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.test.util.ReflectionTestUtils;
import tools.jackson.databind.json.JsonMapper;

/** AI가 이상한 답을 주거나 실패했을 때를 확인한다. */
class ConsultServiceTest {

    private final MemberRepository members = mock(MemberRepository.class);
    private final RelationshipRepository relationships = mock(RelationshipRepository.class);

    @BeforeEach
    void setUp() {
        Member member = new Member("a@example.com", "hash", "종호", "ENFP");
        ReflectionTestUtils.setField(member, "premiumUntil", Instant.parse("2099-01-01T00:00:00Z"));
        given(members.findById(1L)).willReturn(Optional.of(member));
        given(relationships.findByIdAndMemberId(2L, 1L))
                .willReturn(Optional.of(new Relationship(1L, "비밀별명", RelationType.WORK, "ISTJ")));
    }

    private ConsultService service(LlmClient llm) {
        return new ConsultService(members, relationships, llm, JsonMapper.builder().build(), Clock.systemUTC());
    }

    private void expectError(LlmClient llm, int status, String code) {
        assertThatExceptionOfType(ApiException.class)
                .isThrownBy(() -> service(llm).consult(1L, 2L, "상황"))
                .satisfies(e -> {
                    assertThat(e.getStatus().value()).isEqualTo(status);
                    assertThat(e.getCode()).isEqualTo(code);
                });
    }

    @Test
    void 관계와_MBTI와_상황은_보내고_별명은_보내지_않는다() {
        AtomicReference<String> sent = new AtomicReference<>();
        LlmClient llm = (system, user, schema) -> {
            sent.set(user);
            return "{\"summary\":\"a\",\"otherSide\":\"b\",\"action\":\"c\",\"replies\":[\"1\",\"2\",\"3\"]}";
        };

        assertThat(service(llm).consult(1L, 2L, " 회의에서 \"무시\"당했어요 ").replies()).containsExactly("1", "2", "3");

        assertThat(sent.get()).contains("직장", "ENFP", "ISTJ", "회의에서 \\\"무시\\\"당했어요").doesNotContain("비밀별명");
    }

    @ParameterizedTest
    @ValueSource(strings = {
        "",
        "null",
        "죄송하지만 답할 수 없어요",
        "{\"summary\":\"a\",\"otherSide\":\"b\",\"action\":\"c\"}",
        "{\"summary\":\"a\",\"otherSide\":\"b\",\"action\":\"c\",\"replies\":[\"1\",\"2\"]}",
        "{\"summary\":\" \",\"otherSide\":\"b\",\"action\":\"c\",\"replies\":[\"1\",\"2\",\"3\"]}"
    })
    void AI_답변_형식이_틀리면_503(String answer) {
        expectError((system, user, schema) -> answer, 503, "AI_UNAVAILABLE");
    }

    @Test
    void AI_호출이_실패하면_이유에_맞는_오류를_준다() {
        expectError((s, u, j) -> { throw new LlmException(Reason.UNAVAILABLE, "x"); }, 503, "AI_UNAVAILABLE");
        expectError((s, u, j) -> { throw new LlmException(Reason.BLOCKED, "x"); }, 422, "CONSULT_BLOCKED");
    }
}
