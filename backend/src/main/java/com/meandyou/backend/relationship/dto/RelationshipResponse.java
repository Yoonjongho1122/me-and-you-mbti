package com.meandyou.backend.relationship.dto;

import com.meandyou.backend.compatibility.domain.Compatibility;
import com.meandyou.backend.compatibility.domain.Tier;
import com.meandyou.backend.relationship.domain.RelationType;
import com.meandyou.backend.relationship.domain.Relationship;
import java.time.Instant;

/** compatibility는 이미 본 궁합일 때만 채운다. 안 봤으면 null이라 앱이 "궁합 보기"를 보여준다. */
public record RelationshipResponse(
        Long id,
        String nickname,
        RelationType type,
        String mbti,
        SeenCompatibility compatibility,
        Instant createdAt) {

    public record SeenCompatibility(int score, Tier tier) {
    }

    /** @param seen 이미 본 궁합. 안 봤으면 null */
    public static RelationshipResponse of(Relationship r, Compatibility seen) {
        return new RelationshipResponse(
                r.getId(),
                r.getNickname(),
                r.getType(),
                r.getMbti(),
                seen == null ? null : new SeenCompatibility(seen.score(), seen.tier()),
                r.getCreatedAt());
    }
}
