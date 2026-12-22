package com.meandyou.backend.subscription.dto;

import java.time.Instant;

public record SubscriptionResponse(boolean premium, Instant premiumUntil) {
}
