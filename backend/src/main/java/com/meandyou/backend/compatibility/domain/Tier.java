package com.meandyou.backend.compatibility.domain;

/** 궁합 등급. 높은 등급부터 적어야 {@link #fromScore}가 맞게 고른다. */
public enum Tier {
    CHALLENGER(95),
    DIAMOND(85),
    PLATINUM(75),
    GOLD(60),
    SILVER(50),
    BRONZE(0);

    private final int minScore;

    Tier(int minScore) {
        this.minScore = minScore;
    }

    public static Tier fromScore(int score) {
        for (Tier tier : values()) {
            if (score >= tier.minScore) {
                return tier;
            }
        }
        return BRONZE;
    }
}
