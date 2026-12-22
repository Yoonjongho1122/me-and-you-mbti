package com.meandyou.backend.consult.service;

import com.meandyou.backend.common.ApiException;
import com.meandyou.backend.consult.client.LlmClient;
import com.meandyou.backend.consult.client.LlmException;
import com.meandyou.backend.consult.dto.ConsultResponse;
import com.meandyou.backend.member.domain.Member;
import com.meandyou.backend.member.repository.MemberRepository;
import com.meandyou.backend.relationship.domain.Relationship;
import com.meandyou.backend.relationship.repository.RelationshipRepository;
import java.time.Clock;
import java.util.List;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import tools.jackson.core.JacksonException;
import tools.jackson.databind.json.JsonMapper;

/**
 * AI 상담. 프리미엄이면 횟수 제한 없이 쓸 수 있다.
 * 상담 내용과 답변은 저장하지 않는다.
 */
@Service
public class ConsultService {

    private static final Logger log = LoggerFactory.getLogger(ConsultService.class);

    private final MemberRepository members;
    private final RelationshipRepository relationships;
    private final LlmClient llm;
    private final JsonMapper json;
    private final Clock clock;

    public ConsultService(
            MemberRepository members,
            RelationshipRepository relationships,
            LlmClient llm,
            JsonMapper json,
            Clock clock) {
        this.members = members;
        this.relationships = relationships;
        this.llm = llm;
        this.json = json;
        this.clock = clock;
    }

    /** AI 응답은 몇 초씩 걸린다. 그동안 DB 연결을 잡고 있지 않도록 일부러 트랜잭션을 걸지 않는다. */
    public ConsultResponse consult(Long memberId, Long relationshipId, String situation) {
        Member member = members.findById(memberId)
                .orElseThrow(() -> new ApiException(HttpStatus.UNAUTHORIZED, "MEMBER_NOT_FOUND", "다시 로그인해 주세요"));
        if (!member.isPremium(clock.instant())) {
            throw new ApiException(HttpStatus.FORBIDDEN, "PREMIUM_REQUIRED", "AI 상담은 프리미엄 전용이에요");
        }
        Relationship relationship = relationships.findByIdAndMemberId(relationshipId, memberId)
                .orElseThrow(Relationship::notFound);
        if (member.getMbti() == null) {
            throw new ApiException(HttpStatus.CONFLICT, "MY_MBTI_REQUIRED", "내 MBTI를 먼저 등록해 주세요");
        }

        String input = json.writeValueAsString(ConsultPrompt.input(
                relationship.getType(), member.getMbti(), relationship.getMbti(), situation.trim()));
        try {
            return parse(llm.generateJson(ConsultPrompt.SYSTEM, input, ConsultPrompt.SCHEMA));
        } catch (LlmException e) {
            throw switch (e.getReason()) {
                case BLOCKED -> new ApiException(
                        HttpStatus.UNPROCESSABLE_CONTENT, "CONSULT_BLOCKED", "이 내용은 답변할 수 없어요. 표현을 바꿔 다시 적어 주세요");
                case UNAVAILABLE -> unavailable();
            };
        }
    }

    /** AI 답변은 형식이 틀릴 수 있다. 빈 답변을 보여주느니 다시 시도하게 한다. */
    private ConsultResponse parse(String answer) {
        ConsultResponse r;
        try {
            r = json.readValue(answer, ConsultResponse.class);
        } catch (JacksonException e) {
            log.warn("AI 답변이 JSON 형식이 아님");
            throw unavailable();
        }
        if (r == null
                || isBlank(r.summary())
                || isBlank(r.otherSide())
                || isBlank(r.action())
                || r.replies() == null
                || r.replies().size() != ConsultPrompt.REPLY_COUNT
                || r.replies().stream().anyMatch(ConsultService::isBlank)) {
            log.warn("AI 답변에 빠진 항목이 있음");
            throw unavailable();
        }
        return new ConsultResponse(r.summary(), r.otherSide(), r.action(), List.copyOf(r.replies()));
    }

    private static boolean isBlank(String value) {
        return value == null || value.isBlank();
    }

    private static ApiException unavailable() {
        return new ApiException(
                HttpStatus.SERVICE_UNAVAILABLE, "AI_UNAVAILABLE", "지금은 답변을 만들지 못했어요. 잠시 뒤 다시 시도해 주세요");
    }
}
