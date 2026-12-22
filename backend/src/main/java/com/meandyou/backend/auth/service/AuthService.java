package com.meandyou.backend.auth.service;

import com.meandyou.backend.auth.dto.LoginRequest;
import com.meandyou.backend.auth.dto.SignupRequest;
import com.meandyou.backend.auth.dto.TokenResponse;
import com.meandyou.backend.common.ApiException;
import com.meandyou.backend.member.domain.Member;
import com.meandyou.backend.member.repository.MemberRepository;
import java.util.Locale;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AuthService {

    private final MemberRepository members;
    private final PasswordEncoder passwordEncoder;
    private final TokenService tokenService;

    public AuthService(MemberRepository members, PasswordEncoder passwordEncoder, TokenService tokenService) {
        this.members = members;
        this.passwordEncoder = passwordEncoder;
        this.tokenService = tokenService;
    }

    @Transactional
    public TokenResponse signup(SignupRequest req) {
        String email = normalize(req.email());
        if (members.existsByEmail(email)) {
            throw duplicateEmail();
        }
        Member member = new Member(email, passwordEncoder.encode(req.password()), req.nickname().trim(), req.mbti());
        try {
            members.saveAndFlush(member);
        } catch (DataIntegrityViolationException e) {
            // 동시에 같은 이메일로 가입하면 UNIQUE 제약이 막는다.
            throw duplicateEmail();
        }
        return tokenService.issue(member.getId());
    }

    @Transactional
    public TokenResponse login(LoginRequest req) {
        Member member = members.findByEmail(normalize(req.email()))
                .filter(m -> passwordEncoder.matches(req.password(), m.getPasswordHash()))
                // 이메일이 없는지 비밀번호가 틀렸는지 구분해서 알려주지 않는다.
                .orElseThrow(() -> new ApiException(
                        HttpStatus.UNAUTHORIZED, "INVALID_CREDENTIALS", "이메일 또는 비밀번호가 맞지 않아요"));
        return tokenService.issue(member.getId());
    }

    private static String normalize(String email) {
        return email.trim().toLowerCase(Locale.ROOT);
    }

    private static ApiException duplicateEmail() {
        return new ApiException(HttpStatus.CONFLICT, "DUPLICATE_EMAIL", "이미 가입한 이메일이에요");
    }
}
