package com.meandyou.backend.config;

import com.meandyou.backend.consult.client.FakeLlmClient;
import com.meandyou.backend.consult.client.GeminiLlmClient;
import com.meandyou.backend.consult.client.LlmClient;
import java.net.http.HttpClient;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.web.client.RestClient;

/** LLM_PROVIDER 값에 따라 AI 제공자를 고른다. */
@Configuration
@EnableConfigurationProperties(LlmProperties.class)
public class LlmConfig {

    private static final Logger log = LoggerFactory.getLogger(LlmConfig.class);

    @Bean
    LlmClient llmClient(LlmProperties props) {
        return switch (props.provider()) {
            case FAKE -> {
                log.warn("가짜 AI 답변을 쓰는 중. 진짜 답변은 LLM_PROVIDER=gemini로 켠다");
                yield new FakeLlmClient();
            }
            case GEMINI -> gemini(props.gemini());
        };
    }

    private static LlmClient gemini(LlmProperties.Gemini props) {
        var requestFactory = new JdkClientHttpRequestFactory(
                HttpClient.newBuilder().connectTimeout(props.connectTimeout()).build());
        requestFactory.setReadTimeout(props.readTimeout());
        RestClient http = RestClient.builder().baseUrl(props.baseUrl()).requestFactory(requestFactory).build();
        return new GeminiLlmClient(http, props.apiKey(), props.model());
    }
}
