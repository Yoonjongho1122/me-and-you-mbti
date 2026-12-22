package com.meandyou.backend.compatibility.domain;

import com.meandyou.backend.member.domain.Mbti;
import java.util.List;

/**
 * 두 MBTI의 궁합 점수. 규칙은 docs/screens.md와 같다.
 *
 * <ul>
 *   <li>S/N 같으면 40, 다르면 0
 *   <li>E/I 다르면 25, 같으면 15
 *   <li>J/P 다르면 25, 같으면 15
 *   <li>T/F 항상 10
 * </ul>
 */
public record Compatibility(int score, Tier tier, List<AxisScore> axes) {

    public record AxisScore(String axis, boolean same, int score, int max) {
    }

    public static Compatibility of(String me, String other) {
        if (!me.matches(Mbti.PATTERN) || !other.matches(Mbti.PATTERN)) {
            throw new IllegalArgumentException("MBTI는 4글자여야 해요: " + me + ", " + other);
        }
        List<AxisScore> axes = List.of(
                axis("S/N", me, other, 1, 40, 0, 40),
                axis("E/I", me, other, 0, 15, 25, 25),
                axis("J/P", me, other, 3, 15, 25, 25),
                axis("T/F", me, other, 2, 10, 10, 10));
        int score = axes.stream().mapToInt(AxisScore::score).sum();
        return new Compatibility(score, Tier.fromScore(score), axes);
    }

    private static AxisScore axis(
            String name, String me, String other, int index, int ifSame, int ifDifferent, int max) {
        boolean same = me.charAt(index) == other.charAt(index);
        return new AxisScore(name, same, same ? ifSame : ifDifferent, max);
    }
}
