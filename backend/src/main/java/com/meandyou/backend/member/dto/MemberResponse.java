package com.meandyou.backend.member.dto;

import com.meandyou.backend.member.domain.Member;
import java.time.Instant;

public record MemberResponse(Long id, String email, String nickname, String mbti, boolean premium, Instant createdAt) {

    public static MemberResponse from(Member m, Instant now) {
        return new MemberResponse(m.getId(), m.getEmail(), m.getNickname(), m.getMbti(), m.isPremium(now), m.getCreatedAt());
    }
}
