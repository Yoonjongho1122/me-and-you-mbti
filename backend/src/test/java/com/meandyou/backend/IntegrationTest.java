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
@SpringBootTest(properties = "app.jwt.secret=test-only-secret-key-at-least-32-bytes-long!!")
@Import(TestcontainersConfiguration.class)
public @interface IntegrationTest {
}
