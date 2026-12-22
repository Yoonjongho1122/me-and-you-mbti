package com.meandyou.backend.member.controller;

import com.meandyou.backend.member.dto.MbtiChangeRequest;
import com.meandyou.backend.member.dto.MemberResponse;
import com.meandyou.backend.member.dto.WithdrawRequest;
import com.meandyou.backend.member.service.MemberService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/members/me")
public class MemberController {

    private final MemberService memberService;

    public MemberController(MemberService memberService) {
        this.memberService = memberService;
    }

    @GetMapping
    public MemberResponse me(@AuthenticationPrincipal Jwt jwt) {
        return memberService.get(memberId(jwt));
    }

    @PatchMapping("/mbti")
    public MemberResponse changeMbti(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody MbtiChangeRequest req) {
        return memberService.changeMbti(memberId(jwt), req.mbti());
    }

    /** 비밀번호를 본문으로 받으려고 DELETE 대신 POST를 쓴다. DELETE 본문은 중간 서버가 버릴 수 있다. */
    @PostMapping("/withdraw")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void withdraw(@AuthenticationPrincipal Jwt jwt, @Valid @RequestBody WithdrawRequest req) {
        memberService.withdraw(memberId(jwt), req.password());
    }

    private static Long memberId(Jwt jwt) {
        return Long.valueOf(jwt.getSubject());
    }
}
