package com.meandyou.backend.subscription.service;

import com.meandyou.backend.common.ApiException;
import com.meandyou.backend.member.domain.Member;
import com.meandyou.backend.member.repository.MemberRepository;
import com.meandyou.backend.subscription.client.SubscriptionClient;
import com.meandyou.backend.subscription.client.SubscriptionState;
import com.meandyou.backend.subscription.dto.SubscriptionResponse;
import java.time.Clock;
import java.util.Collection;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

/**
 * 결제 서비스의 구독 상태를 회원의 프리미엄 기간에 맞춘다.
 * 알림이나 앱이 보낸 내용은 믿지 않고 항상 결제 서비스에 다시 물어본다.
 */
@Service
public class SubscriptionService {

    private final MemberRepository members;
    private final SubscriptionClient client;
    private final Clock clock;

    public SubscriptionService(MemberRepository members, SubscriptionClient client, Clock clock) {
        this.members = members;
        this.client = client;
        this.clock = clock;
    }

    /** 앱이 구매나 복원을 끝낸 직후 부른다. 알림을 기다리지 않고 바로 프리미엄을 켠다. */
    public SubscriptionResponse sync(Long memberId) {
        sync(load(memberId));
        Member updated = load(memberId);
        return new SubscriptionResponse(updated.isPremium(clock.instant()), updated.getPremiumUntil());
    }

    /** 우리 회원이 아닌 ID는 건너뛴다. */
    public void syncAll(Collection<String> appUserIds) {
        members.findAllByAppUserIdIn(appUserIds).forEach(this::sync);
    }

    /** 바깥 서버를 기다리는 동안 DB 연결을 잡지 않도록 트랜잭션은 저장할 때만 연다. */
    private void sync(Member member) {
        SubscriptionState state = client.fetch(member.getAppUserId());
        members.updatePremium(member.getId(), state.premiumUntil(), state.asOf());
    }

    private Member load(Long memberId) {
        return members.findById(memberId)
                .orElseThrow(() -> new ApiException(HttpStatus.UNAUTHORIZED, "MEMBER_NOT_FOUND", "다시 로그인해 주세요"));
    }
}
