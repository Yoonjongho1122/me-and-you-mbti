import 'package:flutter_test/flutter_test.dart';
import 'package:me_and_you_mbti/models/compatibility.dart';

void main() {
  group('궁합 점수', () {
    test('ENFP × ISFJ = 60점 골드', () {
      final c = calculateCompatibility('ENFP', 'ISFJ');
      expect(c.score, 60);
      expect(c.tier, Tier.gold);
    });

    test('ENFP × INFP = 90점 다이아', () {
      final c = calculateCompatibility('ENFP', 'INFP');
      expect(c.score, 90);
      expect(c.tier, Tier.diamond);
    });

    test('ENFP × ESTJ = 50점 실버', () {
      final c = calculateCompatibility('ENFP', 'ESTJ');
      expect(c.score, 50);
      expect(c.tier, Tier.silver);
    });

    test('ENFP × INTJ = 100점 챌린저', () {
      expect(calculateCompatibility('ENFP', 'INTJ').tier, Tier.challenger);
    });

    test('같은 유형끼리 = 40+15+15+10 = 80점 플래티넘', () {
      final c = calculateCompatibility('ISTJ', 'ISTJ');
      expect(c.score, 80);
      expect(c.tier, Tier.platinum);
    });

    test('S/N이 다르고 나머지가 같으면 40점 브론즈', () {
      final c = calculateCompatibility('ESTJ', 'ENTJ');
      expect(c.score, 40);
      expect(c.tier, Tier.bronze);
    });

    test('잘못된 MBTI는 거절', () {
      expect(() => calculateCompatibility('ENF', 'ISFJ'), throwsArgumentError);
      expect(() => calculateCompatibility('ABCD', 'ISFJ'), throwsArgumentError);
    });
  });
}
