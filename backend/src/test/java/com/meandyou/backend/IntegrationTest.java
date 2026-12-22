package com.meandyou.backend;

import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;

/** 통합 테스트 공통 설정: 전체 앱 + MySQL 컨테이너 + 테스트용 JWT 비밀키. */
@Target(ElementType.TYPE)
@Retention(RetentionPolicy.RUNTIME)
@SpringBootTest(properties = {
    "app.jwt.secret=test-only-secret-key-at-least-32-bytes-long!!",
    // 내 컴퓨터에 LLM_PROVIDER=gemini가 켜져 있어도 테스트가 진짜 AI를 부르지 않게 한다.
    "app.llm.provider=fake",
    "app.revenuecat.webhook-secret=test-webhook-secret"
})
@Import({TestcontainersConfiguration.class, FakeSubscriptionClient.class})
public @interface IntegrationTest {
}
