package com.meandyou.backend.member.dto;

import com.meandyou.backend.member.domain.Member;
import java.time.Instant;

public record MemberResponse(Long id, String email, String nickname, String mbti, Instant createdAt) {

    public static MemberResponse from(Member m) {
        return new MemberResponse(m.getId(), m.getEmail(), m.getNickname(), m.getMbti(), m.getCreatedAt());
    }
}
