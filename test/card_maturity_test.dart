import 'package:test/test.dart';

import 'package:space_cli/src/utils/card_maturity.dart';

void main() {
  group('computeMaturity', () {
    test('returns newCard when no state', () {
      expect(computeMaturity(), CardMaturity.newCard);
    });

    test('returns newCard when fsrsState=0 and streakKnown=0', () {
      expect(
        computeMaturity(fsrsState: 0, streakKnown: 0),
        CardMaturity.newCard,
      );
    });

    test('returns learning for fsrsState=1', () {
      expect(
        computeMaturity(fsrsState: 1, streakKnown: 3),
        CardMaturity.learning,
      );
    });

    test('returns learning for fsrsState=3 (relearning)', () {
      expect(
        computeMaturity(fsrsState: 3, streakKnown: 0),
        CardMaturity.learning,
      );
    });

    test('returns young for review with low stability', () {
      expect(
        computeMaturity(fsrsState: 2, fsrsStability: 15, streakKnown: 5),
        CardMaturity.young,
      );
    });

    test('returns mature for review with high stability', () {
      expect(
        computeMaturity(fsrsState: 2, fsrsStability: 60, streakKnown: 10),
        CardMaturity.mature,
      );
    });

    test('boundary: 30 days stability is mature', () {
      expect(
        computeMaturity(fsrsState: 2, fsrsStability: 30, streakKnown: 5),
        CardMaturity.mature,
      );
    });

    test('boundary: 29.9 days stability is young', () {
      expect(
        computeMaturity(fsrsState: 2, fsrsStability: 29.9, streakKnown: 5),
        CardMaturity.young,
      );
    });

    test('legacy SM-2 card with streakKnown > 0 falls through', () {
      // fsrsState=0 but streakKnown>0 means legacy card, not new
      expect(
        computeMaturity(fsrsState: 0, streakKnown: 5, fsrsStability: 10),
        CardMaturity.young,
      );
    });
  });
}
