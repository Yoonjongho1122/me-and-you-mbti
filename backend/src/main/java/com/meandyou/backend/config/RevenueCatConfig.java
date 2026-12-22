package com.meandyou.backend.config;

import com.meandyou.backend.subscription.client.RevenueCatClient;
import com.meandyou.backend.subscription.client.SubscriptionClient;
import java.net.http.HttpClient;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.web.client.RestClient;

@Configuration
@EnableConfigurationProperties(RevenueCatProperties.class)
public class RevenueCatConfig {

    private static final Logger log = LoggerFactory.getLogger(RevenueCatConfig.class);

    @Bean
    SubscriptionClient subscriptionClient(RevenueCatProperties props) {
        if (props.apiKey() == null || props.apiKey().isBlank()) {
            log.warn("구독 확인이 꺼져 있음. 켜려면 REVENUECAT_API_KEY를 넣는다");
            return appUserId -> {
                throw SubscriptionClient.unavailable();
            };
        }
        var requestFactory = new JdkClientHttpRequestFactory(
                HttpClient.newBuilder().connectTimeout(props.connectTimeout()).build());
        requestFactory.setReadTimeout(props.readTimeout());
        RestClient http = RestClient.builder().baseUrl(props.baseUrl()).requestFactory(requestFactory).build();
        return new RevenueCatClient(http, props.apiKey(), props.entitlement(), props.allowTestStore());
    }
}
