package com.meandyou.backend.auth.dto;

import com.meandyou.backend.member.domain.Mbti;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public final class AuthRequests {

    private AuthRequests() {
    }

    public record Signup(
            @NotBlank(message = "이메일을 입력해 주세요")
            @Email(message = "이메일 형식이 아니에요")
            String email,

            @NotBlank(message = "비밀번호를 입력해 주세요")
            @Size(min = 8, max = 64, message = "비밀번호는 8~64자로 입력해 주세요")
            @Pattern(regexp = "^(?=.*[A-Za-z])(?=.*\\d).+$", message = "비밀번호에 영문과 숫자를 모두 넣어 주세요")
            String password,

            @NotBlank(message = "닉네임을 입력해 주세요")
            @Size(max = 20, message = "닉네임은 20자까지예요")
            String nickname,

            @Pattern(regexp = Mbti.PATTERN, message = Mbti.MESSAGE)
            String mbti) {
    }

    public record Login(
            @NotBlank(message = "이메일을 입력해 주세요") String email,
            @NotBlank(message = "비밀번호를 입력해 주세요") String password) {
    }

    public record Refresh(@NotBlank(message = "리프레시 토큰이 없어요") String refreshToken) {
    }
}
