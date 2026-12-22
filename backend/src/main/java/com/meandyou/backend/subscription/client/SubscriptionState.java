package com.meandyou.backend.subscription.client;

import java.time.Instant;

/**
 * @param premiumUntil 프리미엄이 끝나는 시각. 구독한 적이 없으면 null
 * @param asOf 결제 서비스가 이 상태를 알려준 시각
 */
public record SubscriptionState(Instant premiumUntil, Instant asOf) {
}
