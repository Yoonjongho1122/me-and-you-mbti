package com.meandyou.backend.compatibility.domain;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatIllegalArgumentException;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

/** 앱의 compatibility_test.dart와 같은 예시로 두 계산이 어긋나지 않는지 본다. */
class CompatibilityTest {

    @ParameterizedTest
    @CsvSource({
        "ENFP, INTJ, 100, CHALLENGER",
        "ENFP, INFP, 90, DIAMOND",
        "ISTJ, ISTJ, 80, PLATINUM",
        "ENFP, ISFJ, 60, GOLD",
        "ENFP, ESTJ, 50, SILVER",
        "ESTJ, ENTJ, 40, BRONZE"
    })
    void 점수와_등급(String me, String other, int score, Tier tier) {
        Compatibility c = Compatibility.of(me, other);
        assertThat(c.score()).isEqualTo(score);
        assertThat(c.tier()).isEqualTo(tier);
        assertThat(Compatibility.of(other, me).score()).isEqualTo(score);
    }

    @Test
    void 잘못된_MBTI는_거절() {
        assertThatIllegalArgumentException().isThrownBy(() -> Compatibility.of("ENF", "ISFJ"));
        assertThatIllegalArgumentException().isThrownBy(() -> Compatibility.of("ENFP", "ABCD"));
    }
}
