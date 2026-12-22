package com.meandyou.backend;

import com.meandyou.backend.subscription.client.SubscriptionClient;
import com.meandyou.backend.subscription.client.SubscriptionState;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.context.annotation.Primary;

/** 테스트에서 RevenueCat을 대신한다. 상태를 넣어두지 않은 회원을 조회하면 장애로 본다. */
@Primary
public class FakeSubscriptionClient implements SubscriptionClient {

    public final Map<String, SubscriptionState> states = new ConcurrentHashMap<>();

    @Override
    public SubscriptionState fetch(String appUserId) {
        SubscriptionState state = states.get(appUserId);
        if (state == null) {
            throw SubscriptionClient.unavailable();
        }
        return state;
    }
}
