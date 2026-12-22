package com.meandyou.backend.subscription.controller;

import com.meandyou.backend.subscription.service.RevenueCatWebhookService;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** 로그인 대신 서명으로 확인한다. 서명은 받은 바이트 그대로 계산해야 해서 byte[]로 받는다. */
@RestController
@RequestMapping("/api/v1/webhooks/revenuecat")
public class RevenueCatWebhookController {

    private final RevenueCatWebhookService webhookService;

    public RevenueCatWebhookController(RevenueCatWebhookService webhookService) {
        this.webhookService = webhookService;
    }

    @PostMapping
    public void receive(
            @RequestHeader(name = "X-RevenueCat-Webhook-Signature", required = false) String signature,
            @RequestBody byte[] body) {
        webhookService.handle(signature, body);
    }
}
