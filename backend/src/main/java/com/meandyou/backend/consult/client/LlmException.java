package com.meandyou.backend.consult.client;

public class LlmException extends RuntimeException {

    public enum Reason {
        /** 시간 초과, 한도 초과, 서버 오류처럼 다시 해볼 수 있는 실패. */
        UNAVAILABLE,
        /** 제공자의 안전 정책에 걸려 답변이 막힘. */
        BLOCKED
    }

    private final Reason reason;

    public LlmException(Reason reason, String message) {
        super(message);
        this.reason = reason;
    }

    public Reason getReason() {
        return reason;
    }
}
