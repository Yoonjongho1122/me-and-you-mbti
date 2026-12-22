package com.meandyou.backend.consult.client;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatExceptionOfType;

import com.meandyou.backend.consult.client.LlmException.Reason;
import com.sun.net.httpserver.HttpServer;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.http.HttpClient;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.Map;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.web.client.RestClient;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/** 진짜 Gemini 대신 로컬 HTTP 서버를 띄워서 요청 형식과 실패 처리를 확인한다. */
class GeminiLlmClientTest {

    private HttpServer server;
    private GeminiLlmClient client;

    private int status = 200;
    private String response = "";
    private long delayMillis = 0;

    private String receivedUri;
    private String receivedKey;
    private String receivedBody;

    @BeforeEach
    void setUp() throws Exception {
        server = HttpServer.create(new InetSocketAddress(InetAddress.getLoopbackAddress(), 0), 0);
        server.createContext("/", exchange -> {
            receivedUri = exchange.getRequestURI().toString();
            receivedKey = exchange.getRequestHeaders().getFirst("x-goog-api-key");
            receivedBody = new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8);
            try {
                Thread.sleep(delayMillis);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
            }
            byte[] bytes = response.getBytes(StandardCharsets.UTF_8);
            exchange.getResponseHeaders().add("Content-Type", "application/json; charset=UTF-8");
            exchange.sendResponseHeaders(status, bytes.length);
            exchange.getResponseBody().write(bytes);
            exchange.close();
        });
        server.start();

        var factory = new JdkClientHttpRequestFactory(HttpClient.newHttpClient());
        factory.setReadTimeout(Duration.ofMillis(500));
        RestClient http = RestClient.builder()
                .baseUrl("http://127.0.0.1:" + server.getAddress().getPort())
                .requestFactory(factory)
                .build();
        client = new GeminiLlmClient(http, "test-key", "test-model");
    }

    @AfterEach
    void tearDown() {
        server.stop(0);
    }

    private String call() {
        return client.generateJson("지시문", "입력", Map.of("type", "object"));
    }

    private void expectFailure(Reason reason) {
        assertThatExceptionOfType(LlmException.class)
                .isThrownBy(this::call)
                .satisfies(e -> assertThat(e.getReason()).isEqualTo(reason));
    }

    @Test
    void 공식_문서_형식으로_보내고_답변_글자만_꺼낸다() {
        response = """
                {"candidates":[{"finishReason":"STOP","content":{"parts":[
                  {"thought":true,"text":"생각 중"},{"text":"{\\"a\\":"},{"text":"1}"}]}}]}
                """;

        assertThat(call()).isEqualTo("{\"a\":1}");

        assertThat(receivedUri).isEqualTo("/v1beta/models/test-model:generateContent");
        assertThat(receivedKey).isEqualTo("test-key");
        JsonNode body = JsonMapper.builder().build().readTree(receivedBody);
        assertThat(body.at("/systemInstruction/parts/0/text").asString()).isEqualTo("지시문");
        assertThat(body.at("/contents/0/parts/0/text").asString()).isEqualTo("입력");
        assertThat(body.at("/generationConfig/responseMimeType").asString()).isEqualTo("application/json");
        assertThat(body.at("/generationConfig/responseJsonSchema/type").asString()).isEqualTo("object");
    }

    @Test
    void 안전_정책에_걸리면_BLOCKED() {
        response = "{\"promptFeedback\":{\"blockReason\":\"SAFETY\"}}";
        expectFailure(Reason.BLOCKED);

        response = "{\"candidates\":[{\"finishReason\":\"SAFETY\"}]}";
        expectFailure(Reason.BLOCKED);
    }

    @Test
    void 한도_초과나_잘린_답변은_UNAVAILABLE() {
        status = 429;
        response = "{\"error\":{\"code\":429}}";
        expectFailure(Reason.UNAVAILABLE);

        status = 200;
        response = "{\"candidates\":[{\"finishReason\":\"MAX_TOKENS\",\"content\":{\"parts\":[{\"text\":\"{\"}]}}]}";
        expectFailure(Reason.UNAVAILABLE);
    }

    @Test
    void 답이_너무_늦으면_기다리지_않고_UNAVAILABLE() {
        delayMillis = 1500;
        response = "{}";
        expectFailure(Reason.UNAVAILABLE);
    }
}
