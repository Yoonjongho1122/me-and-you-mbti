package com.meandyou.backend.common;

import org.springframework.http.HttpStatus;

/** 클라이언트에게 그대로 보여줄 수 있는 오류. code는 앱이 분기할 때 쓴다. */
public class ApiException extends RuntimeException {

    private final HttpStatus status;
    private final String code;

    public ApiException(HttpStatus status, String code, String message) {
        super(message);
        this.status = status;
        this.code = code;
    }

    public HttpStatus getStatus() {
        return status;
    }

    public String getCode() {
        return code;
    }
}
