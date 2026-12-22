package com.meandyou.backend.auth.dto;

import jakarta.validation.constraints.NotBlank;

public record RefreshRequest(@NotBlank(message = "리프레시 토큰이 없어요") String refreshToken) {
}
