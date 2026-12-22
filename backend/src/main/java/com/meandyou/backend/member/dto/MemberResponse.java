package com.meandyou.backend.member.dto;

import com.meandyou.backend.member.domain.Member;
import java.time.Instant;

/** appUserId는 앱이 결제 SDK에 로그인할 때 쓴다. */
public record MemberResponse(Long id, String email, String nickname, String mbti, boolean premium, String appUserId, Instant createdAt) {

    public static MemberResponse from(Member m, Instant now) {
        return new MemberResponse(m.getId(), m.getEmail(), m.getNickname(), m.getMbti(), m.isPremium(now),
                m.getAppUserId(), m.getCreatedAt());
    }
}
