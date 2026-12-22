package com.meandyou.backend.compatibility.service;

import com.meandyou.backend.common.ApiException;
import com.meandyou.backend.compatibility.domain.CompatView;
import com.meandyou.backend.compatibility.domain.Compatibility;
import com.meandyou.backend.compatibility.repository.CompatViewRepository;
import com.meandyou.backend.member.domain.Member;
import com.meandyou.backend.member.repository.MemberRepository;
import com.meandyou.backend.relationship.domain.Relationship;
import com.meandyou.backend.relationship.repository.RelationshipRepository;
import java.time.Clock;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 궁합 열기와 하루 횟수 제한 (무료 1개, 프리미엄 20개). */
@Service
public class CompatibilityService {

    static final int FREE_PER_DAY = 1;
    static final int PREMIUM_PER_DAY = 20;

    /** 하루는 한국 시간 자정에 바뀐다. */
    private static final ZoneId KST = ZoneId.of("Asia/Seoul");

    private final MemberRepository members;
    private final RelationshipRepository relationships;
    private final CompatViewRepository views;
    private final Clock clock;

    public CompatibilityService(
            MemberRepository members, RelationshipRepository relationships, CompatViewRepository views, Clock clock) {
        this.members = members;
        this.relationships = relationships;
        this.views = views;
        this.clock = clock;
    }

    public record Usage(int perDay, int used, int left) {
        static Usage of(int perDay, int used) {
            // 프리미엄이 끝난 날에는 used가 perDay보다 클 수 있다.
            return new Usage(perDay, used, Math.max(0, perDay - used));
        }
    }

    public record Result(String myMbti, String otherMbti, Compatibility compatibility, Usage usage) {
    }

    /**
     * 궁합을 연다. 처음 보는 조합이면 오늘 횟수를 1회 쓰고, 이미 본 조합이면 횟수 없이 다시 보여준다.
     * 내 MBTI나 상대 MBTI가 바뀌면 결과가 달라지므로 새 조합으로 센다.
     */
    @Transactional
    public Result open(Long memberId, Long relationshipId) {
        // 동시에 여러 번 눌러도 한도를 넘지 못하게 회원 행을 먼저 잠근다.
        Member member = members.findByIdForUpdate(memberId).orElseThrow(CompatibilityService::memberNotFound);
        Relationship relationship = relationships.findByIdAndMemberId(relationshipId, memberId)
                .orElseThrow(Relationship::notFound);
        if (member.getMbti() == null) {
            throw new ApiException(HttpStatus.CONFLICT, "MY_MBTI_REQUIRED", "내 MBTI를 먼저 등록해 주세요");
        }

        String mine = member.getMbti();
        String other = relationship.getMbti();
        LocalDate today = today(clock);
        Usage usage = usage(member, today);

        if (!views.existsByRelationshipIdAndMyMbtiAndOtherMbti(relationshipId, mine, other)) {
            if (usage.left() == 0) {
                throw new ApiException(
                        HttpStatus.TOO_MANY_REQUESTS, "COMPAT_LIMIT_REACHED", "오늘 볼 수 있는 궁합을 다 봤어요");
            }
            views.save(new CompatView(memberId, relationshipId, mine, other, today));
            usage = Usage.of(usage.perDay(), usage.used() + 1);
        }
        return new Result(mine, other, Compatibility.of(mine, other), usage);
    }

    @Transactional(readOnly = true)
    public Usage usageToday(Long memberId) {
        Member member = members.findById(memberId).orElseThrow(CompatibilityService::memberNotFound);
        return usage(member, today(clock));
    }

    /** 이미 본 궁합만 관계 id별로 돌려준다. 안 본 관계는 들어 있지 않다. */
    @Transactional(readOnly = true)
    public Map<Long, Compatibility> seen(Long memberId, List<Relationship> relations) {
        Optional<String> mine = members.findById(memberId).map(Member::getMbti);
        if (mine.isEmpty()) {
            return Map.of();
        }
        Map<Long, Relationship> byId = relations.stream()
                .collect(Collectors.toMap(Relationship::getId, Function.identity()));
        return views.findAllByMemberIdAndMyMbtiAndRelationshipIdIsNotNull(memberId, mine.get()).stream()
                .filter(v -> byId.containsKey(v.getRelationshipId())
                        && byId.get(v.getRelationshipId()).getMbti().equals(v.getOtherMbti()))
                .collect(Collectors.toMap(
                        CompatView::getRelationshipId, v -> Compatibility.of(mine.get(), v.getOtherMbti())));
    }

    private Usage usage(Member member, LocalDate today) {
        int perDay = member.isPremium(clock.instant()) ? PREMIUM_PER_DAY : FREE_PER_DAY;
        return Usage.of(perDay, views.countByMemberIdAndViewedOn(member.getId(), today));
    }

    static LocalDate today(Clock clock) {
        return LocalDate.ofInstant(clock.instant(), KST);
    }

    private static ApiException memberNotFound() {
        return new ApiException(HttpStatus.UNAUTHORIZED, "MEMBER_NOT_FOUND", "다시 로그인해 주세요");
    }
}
