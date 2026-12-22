package com.meandyou.backend.member.service;

import com.meandyou.backend.common.ApiException;
import com.meandyou.backend.member.domain.Member;
import com.meandyou.backend.member.dto.MemberResponse;
import com.meandyou.backend.member.repository.MemberRepository;
import java.time.Clock;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 내 정보 조회, 내 MBTI 변경, 회원 탈퇴. */
@Service
public class MemberService {

    private final MemberRepository members;
    private final PasswordEncoder passwordEncoder;
    private final Clock clock;

    public MemberService(MemberRepository members, PasswordEncoder passwordEncoder, Clock clock) {
        this.members = members;
        this.passwordEncoder = passwordEncoder;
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

    /**
     * 회원을 바로 지운다. 로그인 토큰, 관계, 궁합 기록은 DB 외래 키(ON DELETE CASCADE)로 함께 지워진다.
     * 스토어 구독은 서버가 해지할 수 없어서 앱이 따로 안내한다.
     */
    @Transactional
    public void withdraw(Long memberId, String password) {
        Member member = load(memberId);
        if (!passwordEncoder.matches(password, member.getPasswordHash())) {
            // 401이면 앱이 로그인 만료로 알고 로그아웃한다.
            throw new ApiException(HttpStatus.FORBIDDEN, "WRONG_PASSWORD", "비밀번호가 맞지 않아요");
        }
        members.delete(member);
    }

    private Member load(Long memberId) {
        // 탈퇴 등으로 회원이 없어졌는데 토큰이 아직 살아 있는 경우.
        return members.findById(memberId)
                .orElseThrow(() -> new ApiException(HttpStatus.UNAUTHORIZED, "MEMBER_NOT_FOUND", "다시 로그인해 주세요"));
    }
}
