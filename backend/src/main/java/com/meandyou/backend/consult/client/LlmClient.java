package com.meandyou.backend.consult.client;

import java.util.Map;

/** AI 모델 호출. 제공자(Gemini 등)를 바꿀 때 구현체만 바꾸면 된다. */
public interface LlmClient {

    /**
     * 지시문과 입력을 보내고 JSON 문자열을 받는다.
     *
     * @param system 모델에게 주는 지시문
     * @param user 사용자 입력
     * @param schema 답변이 따라야 할 JSON Schema
     * @throws LlmException 답변을 받지 못했을 때
     */
    String generateJson(String system, String user, Map<String, Object> schema);
}
