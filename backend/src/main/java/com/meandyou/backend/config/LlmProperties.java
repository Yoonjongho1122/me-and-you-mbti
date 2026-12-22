package com.meandyou.backend.config;

import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties("app.llm")
public record LlmProperties(Provider provider, Gemini gemini) {

    public enum Provider {
        FAKE,
        GEMINI
    }

    public record Gemini(String baseUrl, String apiKey, String model, Duration connectTimeout, Duration readTimeout) {
    }

    public LlmProperties {
        if (provider == Provider.GEMINI && (gemini.apiKey() == null || gemini.apiKey().isBlank())) {
            throw new IllegalStateException("LLM_PROVIDER=gemini인데 GEMINI_API_KEY 환경변수가 없어요");
        }
    }
}
