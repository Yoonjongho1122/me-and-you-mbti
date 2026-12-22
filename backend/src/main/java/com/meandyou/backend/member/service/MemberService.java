package com.meandyou.backend.member.service;

import com.meandyou.backend.common.ApiException;
import com.meandyou.backend.member.domain.Member;
import com.meandyou.backend.member.dto.MemberResponse;
import com.meandyou.backend.member.repository.MemberRepository;
import java.time.Clock;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 내 정보 조회와 내 MBTI 변경. */
@Service
public class MemberService {

    private final MemberRepository members;
    private final Clock clock;

    public MemberService(MemberRepository members, Clock clock) {
        this.members = members;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public MemberResponse get(Long memberId) {
        return MemberResponse.from(load(memberId), clock.instant());
    }

    @Transactional
    public MemberResponse changeMbti(Long memberId, String mbti) {
        Member member = load(memberId);
        member.changeMbti(mbti);
        return MemberResponse.from(member, clock.instant());
    }

    private Member load(Long memberId) {
        // 탈퇴 등으로 회원이 없어졌는데 토큰이 아직 살아 있는 경우.
        return members.findById(memberId)
                .orElseThrow(() -> new ApiException(HttpStatus.UNAUTHORIZED, "MEMBER_NOT_FOUND", "다시 로그인해 주세요"));
    }
}
