package com.meandyou.backend.member.dto;

import com.meandyou.backend.member.domain.Mbti;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

public record MbtiChangeRequest(
        @NotBlank(message = Mbti.MESSAGE)
        @Pattern(regexp = Mbti.PATTERN, message = Mbti.MESSAGE)
        String mbti) {
}
