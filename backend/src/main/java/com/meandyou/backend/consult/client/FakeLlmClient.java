package com.meandyou.backend.consult.client;

import java.util.Map;

/** API 키 없이 개발하고 테스트할 때 쓴다. 입력과 상관없이 같은 답을 준다. */
public class FakeLlmClient implements LlmClient {

    @Override
    public String generateJson(String system, String user, Map<String, Object> schema) {
        return """
                {
                  "summary": "[가짜 답변] 답장이 늦어져서 마음이 쓰이는 상황이에요.",
                  "otherSide": "바쁘거나 답장을 고민하고 있을 수도 있어요. 한 가지 이유로 단정하긴 어려워요.",
                  "action": "부담 없는 짧은 안부로 먼저 연락해 보세요.",
                  "replies": [
                    "요즘 바쁘지? 시간 될 때 연락 줘",
                    "갑자기 생각나서! 오늘 하루 어땠어?",
                    "어제 얘기한 영화 봤어? 궁금해서 연락했어"
                  ]
                }
                """;
    }
}
