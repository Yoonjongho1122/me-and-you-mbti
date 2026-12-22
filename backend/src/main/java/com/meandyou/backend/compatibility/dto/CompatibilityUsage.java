package com.meandyou.backend.compatibility.dto;

/** 오늘 궁합 횟수. */
public record CompatibilityUsage(int perDay, int used, int left) {

    public static CompatibilityUsage of(int perDay, int used) {
        // 프리미엄이 끝난 날에는 used가 perDay보다 클 수 있다.
        return new CompatibilityUsage(perDay, used, Math.max(0, perDay - used));
    }
}
