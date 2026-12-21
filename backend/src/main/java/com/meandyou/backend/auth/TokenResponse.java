package com.meandyou.backend.auth;

public record TokenResponse(String accessToken, String refreshToken, long expiresIn) {
}
