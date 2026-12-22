package com.meandyou.backend.subscription.client;

import com.meandyou.backend.common.ApiException;
import org.springframework.http.HttpStatus;

/** 결제 서비스에서 지금 구독 상태를 조회한다. */
@FunctionalInterface
public interface SubscriptionClient {

    /** @throws ApiException 조회하지 못했을 때. 이때는 기존 프리미엄 상태를 바꾸지 않는다 */
    SubscriptionState fetch(String appUserId);

    static ApiException unavailable() {
        return new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "SUBSCRIPTION_UNAVAILABLE",
                "구독 상태를 확인하지 못했어요. 잠시 뒤 다시 시도해 주세요");
    }
}
