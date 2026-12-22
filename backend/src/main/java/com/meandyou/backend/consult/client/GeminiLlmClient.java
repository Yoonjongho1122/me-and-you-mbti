package com.meandyou.backend.consult.client;

import com.meandyou.backend.consult.client.LlmException.Reason;
import java.util.List;
import java.util.Map;
import java.util.Set;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.MediaType;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestClientResponseException;
import tools.jackson.databind.JsonNode;

/**
 * Gemini generateContent API 호출.
 * 상담 내용은 민감하므로 입력과 답변, 오류 본문을 로그에 남기지 않는다.
 */
public class GeminiLlmClient implements LlmClient {

    private static final Logger log = LoggerFactory.getLogger(GeminiLlmClient.class);

    /** 생각 토큰까지 포함한 상한. 비용이 끝없이 늘지 않게 막는다. */
    private static final int MAX_OUTPUT_TOKENS = 2048;

    private static final Set<String> BLOCKED_FINISH_REASONS =
            Set.of("SAFETY", "PROHIBITED_CONTENT", "BLOCKLIST", "SPII");

    private final RestClient http;
    private final String apiKey;
    private final String model;

    public GeminiLlmClient(RestClient http, String apiKey, String model) {
        this.http = http;
        this.apiKey = apiKey;
        this.model = model;
    }

    @Override
    public String generateJson(String system, String user, Map<String, Object> schema) {
        Map<String, Object> body = Map.of(
                "systemInstruction", Map.of("parts", List.of(Map.of("text", system))),
                "contents", List.of(Map.of("role", "user", "parts", List.of(Map.of("text", user)))),
                "generationConfig", Map.of(
                        "responseMimeType", "application/json",
                        "responseJsonSchema", schema,
                        "maxOutputTokens", MAX_OUTPUT_TOKENS,
                        "thinkingConfig", Map.of("thinkingLevel", "LOW")));
        return extractText(call(body));
    }

    private JsonNode call(Map<String, Object> body) {
        try {
            JsonNode response = http.post()
                    .uri("/v1beta/models/{model}:generateContent", model)
                    // 키를 주소에 넣으면 로그에 남을 수 있어서 헤더로 보낸다.
                    .header("x-goog-api-key", apiKey)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(body)
                    .retrieve()
                    .body(JsonNode.class);
            if (response == null) {
                throw new LlmException(Reason.UNAVAILABLE, "빈 응답");
            }
            return response;
        } catch (RestClientResponseException e) {
            log.warn("Gemini 호출 실패: status={}", e.getStatusCode().value());
            throw new LlmException(Reason.UNAVAILABLE, "HTTP " + e.getStatusCode().value());
        } catch (RestClientException e) {
            log.warn("Gemini 호출 실패: {}", e.getClass().getSimpleName());
            throw new LlmException(Reason.UNAVAILABLE, "연결 실패");
        }
    }

    private static String extractText(JsonNode response) {
        if (response.path("promptFeedback").has("blockReason")) {
            throw new LlmException(Reason.BLOCKED, "입력이 차단됨");
        }
        JsonNode candidate = response.path("candidates").path(0);
        String finishReason = candidate.path("finishReason").asString("");
        if (BLOCKED_FINISH_REASONS.contains(finishReason)) {
            throw new LlmException(Reason.BLOCKED, "답변이 차단됨");
        }
        if (!finishReason.equals("STOP")) {
            log.warn("Gemini 답변이 끝까지 오지 않음: finishReason={}", finishReason);
            throw new LlmException(Reason.UNAVAILABLE, "finishReason=" + finishReason);
        }
        StringBuilder text = new StringBuilder();
        for (JsonNode part : candidate.path("content").path("parts")) {
            if (!part.path("thought").asBoolean(false)) {
                text.append(part.path("text").asString(""));
            }
        }
        return text.toString();
    }
}
