package com.meandyou.backend.member.controller;

import com.meandyou.backend.common.ApiException;
import com.meandyou.backend.member.domain.Mbti;
import com.meandyou.backend.member.domain.Member;
import com.meandyou.backend.member.repository.MemberRepository;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import java.time.Instant;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/members/me")
public class MemberController {

    private final MemberRepository members;

    public MemberController(MemberRepository members) {
        this.members = members;
    }

    public record MeResponse(Long id, String email, String nickname, String mbti, Instant createdAt) {
        static MeResponse of(Member m) {
            return new MeResponse(m.getId(), m.getEmail(), m.getNickname(), m.getMbti(), m.getCreatedAt());
        }
    }

    public record MbtiRequest(
            @NotBlank(message = Mbti.MESSAGE) @Pattern(regexp = Mbti.PATTERN, message = Mbti.MESSAGE) String mbti) {
    }

    @GetMapping
    @Transactional(readOnly = true)
    public MeResponse me(@AuthenticationPrincipal Jwt jwt) {
        return MeResponse.of(load(jwt));
    }

    @PatchMapping("/mbti")
    @Transactional
    public MeResponse changeMbti(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody MbtiRequest req) {
        Member m = load(jwt);
        m.changeMbti(req.mbti());
        return MeResponse.of(m);
    }

    private Member load(Jwt jwt) {
        // 탈퇴 등으로 회원이 없어졌는데 토큰이 아직 살아 있는 경우.
        return members.findById(Long.valueOf(jwt.getSubject()))
                .orElseThrow(() -> new ApiException(HttpStatus.UNAUTHORIZED, "MEMBER_NOT_FOUND", "다시 로그인해 주세요"));
    }
}
