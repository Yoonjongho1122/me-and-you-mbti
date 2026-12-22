package com.meandyou.backend.subscription.controller;

import com.meandyou.backend.subscription.dto.SubscriptionResponse;
import com.meandyou.backend.subscription.service.SubscriptionService;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/subscription")
public class SubscriptionController {

    private final SubscriptionService subscriptionService;

    public SubscriptionController(SubscriptionService subscriptionService) {
        this.subscriptionService = subscriptionService;
    }

    @PostMapping("/sync")
    public SubscriptionResponse sync(@AuthenticationPrincipal Jwt jwt) {
        return subscriptionService.sync(Long.valueOf(jwt.getSubject()));
    }
}
