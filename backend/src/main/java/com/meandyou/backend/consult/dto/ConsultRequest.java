package com.meandyou.backend.consult.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record ConsultRequest(
        @NotBlank(message = "지금 상황을 적어 주세요")
        @Size(max = 1000, message = "상황은 1000자까지 적을 수 있어요")
        String situation) {
}
