package com.meandyou.backend.relationship.dto;

import com.meandyou.backend.member.domain.Mbti;
import com.meandyou.backend.relationship.domain.RelationType;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record RelationshipRequest(
        @NotBlank(message = "별명을 입력해 주세요")
        @Size(max = 10, message = "별명은 10자까지예요")
        String nickname,

        @NotNull(message = "관계 유형을 골라 주세요")
        RelationType type,

        @NotBlank(message = Mbti.MESSAGE)
        @Pattern(regexp = Mbti.PATTERN, message = Mbti.MESSAGE)
        String mbti) {
}
