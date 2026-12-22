package com.meandyou.backend.auth.service;

import com.meandyou.backend.auth.domain.RefreshToken;
import com.meandyou.backend.auth.dto.TokenResponse;
import com.meandyou.backend.auth.repository.RefreshTokenRepository;
import com.meandyou.backend.common.ApiException;
import com.meandyou.backend.config.JwtProperties;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;
import org.springframework.http.HttpStatus;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 액세스 토큰(JWT, 짧게)과 리프레시 토큰(랜덤 문자열, 길게)을 발급한다.
 * 리프레시 토큰은 쓸 때마다 새로 바꾼다(rotation). 이미 쓴 토큰은 다시 못 쓴다.
 */
@Service
public class TokenService {

    private static final String ISSUER = "me-and-you-mbti";

    private final JwtEncoder jwtEncoder;
    private final JwtProperties props;
    private final RefreshTokenRepository refreshTokens;
    private final Clock clock;
    private final SecureRandom random = new SecureRandom();

    public TokenService(JwtEncoder jwtEncoder, JwtProperties props, RefreshTokenRepository refreshTokens, Clock clock) {
        this.jwtEncoder = jwtEncoder;
        this.props = props;
        this.refreshTokens = refreshTokens;
        this.clock = clock;
    }

    @Transactional
    public TokenResponse issue(Long memberId) {
        Instant now = clock.instant();
        JwtClaimsSet claims = JwtClaimsSet.builder()
                .issuer(ISSUER)
                .subject(String.valueOf(memberId))
                .issuedAt(now)
                .expiresAt(now.plus(props.accessTtl()))
                .build();
        JwsHeader header = JwsHeader.with(MacAlgorithm.HS256).build();
        String accessToken = jwtEncoder.encode(JwtEncoderParameters.from(header, claims)).getTokenValue();

        String refreshToken = newRandomToken();
        refreshTokens.save(new RefreshToken(memberId, sha256(refreshToken), now.plus(props.refreshTtl())));

        return new TokenResponse(accessToken, refreshToken, props.accessTtl().toSeconds());
    }

    /** 리프레시 토큰으로 새 토큰 한 쌍을 받는다. 쓴 토큰은 지운다. */
    @Transactional
    public TokenResponse rotate(String refreshToken) {
        RefreshToken saved = refreshTokens.findByTokenHash(sha256(refreshToken))
                .orElseThrow(TokenService::invalidRefresh);
        refreshTokens.delete(saved);
        if (saved.isExpired(clock.instant())) {
            throw invalidRefresh();
        }
        return issue(saved.getMemberId());
    }

    @Transactional
    public void revoke(String refreshToken) {
        refreshTokens.deleteByTokenHash(sha256(refreshToken));
    }

    private static ApiException invalidRefresh() {
        return new ApiException(HttpStatus.UNAUTHORIZED, "INVALID_REFRESH_TOKEN", "다시 로그인해 주세요");
    }

    private String newRandomToken() {
        byte[] bytes = new byte[32];
        random.nextBytes(bytes);
        return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
    }

    static String sha256(String value) {
        try {
            byte[] digest = MessageDigest.getInstance("SHA-256").digest(value.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(digest);
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }
}
