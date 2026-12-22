package com.meandyou.backend.member.domain;

/** MBTI 4글자 검증용 정규식 (E/I, S/N, T/F, J/P). */
public final class Mbti {

    public static final String PATTERN = "^[EI][SN][TF][JP]$";
    public static final String MESSAGE = "MBTI는 ENFP처럼 4글자로 입력해 주세요";

    private Mbti() {
    }
}
