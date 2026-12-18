import 'package:flutter_test/flutter_test.dart';
import 'package:personal_hub/features/friends/data/models/friend_models.dart';
import 'package:personal_hub/features/friends/domain/friend_calculator.dart';

void main() {
  group('FriendCalculator', () {
    test('computes net balance as gave - took - received + paid', () {
      final entries = [
        FriendEntry(
          id: '1',
          friendId: 'f1',
          type: FriendEntryType.gave,
          amountPaise: 100000, // +1000
          note: '',
          date: DateTime(2026, 12, 1),
        ),
        FriendEntry(
          id: '2',
          friendId: 'f1',
          type: FriendEntryType.took,
          amountPaise: 20000, // -200
          note: '',
          date: DateTime(2026, 12, 2),
        ),
        FriendEntry(
          id: '3',
          friendId: 'f1',
          type: FriendEntryType.received,
          amountPaise: 30000, // -300
          note: '',
          date: DateTime(2026, 12, 3),
        ),
        FriendEntry(
          id: '4',
          friendId: 'f1',
          type: FriendEntryType.paid,
          amountPaise: 10000, // +100
          note: '',
          date: DateTime(2026, 12, 4),
        ),
      ];
      expect(FriendCalculator.computeNetBalancePaise(entries), 60000);
    });

    test('validates settlements accurately', () {
      final partial = FriendCalculator.validateSettlement(
        currentNetPaise: 50000,
        settlementAmountPaise: 20000,
      );
      expect(partial.isValid, isTrue);
      expect(partial.entryType, FriendEntryType.received);

      final iOweFull = FriendCalculator.validateSettlement(
        currentNetPaise: -40000,
        settlementAmountPaise: 40000,
      );
      expect(iOweFull.isValid, isTrue);
      expect(iOweFull.entryType, FriendEntryType.paid);

      final tooHigh = FriendCalculator.validateSettlement(
        currentNetPaise: 50000,
        settlementAmountPaise: 60000,
      );
      expect(tooHigh.isValid, isFalse);

      final settled = FriendCalculator.validateSettlement(
        currentNetPaise: 0,
        settlementAmountPaise: 1000,
      );
      expect(settled.isValid, isFalse);
    });

    test('aggregates youWillGet and youWillGive totals', () {
      final totals = FriendCalculator.computeTotals({
        'a': 50000,
        'b': -20000,
        'c': 30000,
        'd': 0,
      });
      expect(totals.youWillGetPaise, 80000);
      expect(totals.youWillGivePaise, 20000);
    });
  });
}
