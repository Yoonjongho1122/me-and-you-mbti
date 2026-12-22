package com.meandyou.backend.config;

import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * @param apiKey 서버 전용 비밀 키. 비어 있으면 구독 확인을 끈다
 * @param webhookSecret 알림 서명 검증 키. 비어 있으면 알림을 모두 거절한다
 * @param entitlement RevenueCat에 만든 프리미엄 권한 이름
 * @param allowTestStore 가짜 결제(Test Store)도 프리미엄으로 볼지. 배포 환경에서는 켜지 않는다
 */
@ConfigurationProperties("app.revenuecat")
public record RevenueCatProperties(
        String baseUrl,
        String apiKey,
        String webhookSecret,
        String entitlement,
        boolean allowTestStore,
        Duration connectTimeout,
        Duration readTimeout) {
}
