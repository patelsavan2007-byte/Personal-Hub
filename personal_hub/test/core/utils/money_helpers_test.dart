import 'package:flutter_test/flutter_test.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';
import 'package:personal_hub/features/money/domain/money_calculator.dart';

void main() {
  group('MoneyHelpers', () {
    test('formats Indian rupee grouping using en_IN', () {
      expect(MoneyHelpers.formatPaise(0), '₹0');
      expect(MoneyHelpers.formatPaise(50000), '₹500');
      expect(MoneyHelpers.formatPaise(10000000), '₹1,00,000');
      expect(MoneyHelpers.formatPaise(1250050), '₹12,500.50');
      expect(MoneyHelpers.formatPaise(-25000), '-₹250');
    });

    test('formats signed amounts with + or - prefix', () {
      expect(MoneyHelpers.formatSignedPaise(50000, isPositive: true), '+₹500');
      expect(MoneyHelpers.formatSignedPaise(50000, isPositive: false), '-₹500');
    });

    test('parses rupee strings to integer paise without double precision loss', () {
      expect(MoneyHelpers.parseRupeesToPaise('500'), 50000);
      expect(MoneyHelpers.parseRupeesToPaise('1,250.5'), 125050);
      expect(MoneyHelpers.parseRupeesToPaise('₹99.99'), 9999);
      expect(MoneyHelpers.parseRupeesToPaise('abc'), isNull);
    });
  });

  group('MoneyCalculator', () {
    final txs = [
      MoneyTransaction(
        id: '1',
        type: TransactionType.income,
        amountPaise: 500000,
        category: 'Pocket money',
        note: '',
        date: DateTime(2026, 12, 1),
      ),
      MoneyTransaction(
        id: '2',
        type: TransactionType.expense,
        amountPaise: 12000,
        category: 'Food',
        note: 'Lunch',
        date: DateTime(2026, 12, 5),
      ),
      MoneyTransaction(
        id: '3',
        type: TransactionType.expense,
        amountPaise: 30000,
        category: 'Travel',
        note: 'Bus',
        date: DateTime(2026, 11, 20),
      ),
    ];

    test('computes current overall balance in integer paise', () {
      expect(
        MoneyCalculator.computeCurrentBalancePaise(
          openingBalancePaise: 100000,
          transactions: txs,
        ),
        558000, // 1000 + 5000 - 120 - 300 = 5580 Rs
      );
    });

    test('computes month summary scoped to selected year and month', () {
      final summary = MoneyCalculator.computeMonthSummary(
        transactions: txs,
        year: 2026,
        month: 12,
      );
      expect(summary.incomePaise, 500000);
      expect(summary.spentPaise, 12000);
      expect(summary.netPaise, 488000);
      expect(summary.transactions.length, 2);
      expect(summary.categoryBreakdown.first.category, 'Food');
    });
  });
}
