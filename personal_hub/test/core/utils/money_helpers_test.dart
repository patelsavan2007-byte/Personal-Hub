import 'package:flutter_test/flutter_test.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';
import 'package:personal_hub/features/money/domain/amount_calculator.dart';
import 'package:personal_hub/features/money/domain/money_calculator.dart';

void main() {
  group('MoneyHelpers', () {
    test('formats Indian rupee grouping always with two decimals', () {
      expect(MoneyHelpers.formatPaise(0), '₹0.00');
      expect(MoneyHelpers.formatPaise(50000), '₹500.00');
      expect(MoneyHelpers.formatPaise(10000000), '₹1,00,000.00');
      expect(MoneyHelpers.formatPaise(136800), '₹1,368.00');
      expect(MoneyHelpers.formatPaise(1250050), '₹12,500.50');
      expect(MoneyHelpers.formatPaise(-25000), '-₹250.00');
    });

    test('formats signed amounts with + or - prefix', () {
      expect(MoneyHelpers.formatSignedPaise(50000, isPositive: true), '+₹500.00');
      expect(MoneyHelpers.formatSignedPaise(50000, isPositive: false), '-₹500.00');
      expect(MoneyHelpers.formatSignedPaise(0, isPositive: true), '₹0.00');
    });

    test('parses rupee strings to integer paise without double precision loss', () {
      expect(MoneyHelpers.parseRupeesToPaise('500'), 50000);
      expect(MoneyHelpers.parseRupeesToPaise('1,368.50'), 136850);
      expect(MoneyHelpers.parseRupeesToPaise('1368.5'), 136850);
      expect(MoneyHelpers.parseRupeesToPaise('₹99.99'), 9999);
      expect(MoneyHelpers.parseRupeesToPaise('-10'), isNull);
      expect(MoneyHelpers.parseRupeesToPaise('-10', allowNegative: true), -1000);
      expect(MoneyHelpers.parseRupeesToPaise('abc'), isNull);
    });
  });

  group('AmountCalculator', () {
    test('evaluates precedence, decimals, rounding half up, and trailing operators', () {
      expect(AmountCalculator.evaluateToPaise('10+5*2'), 2000);
      expect(AmountCalculator.evaluateToPaise('100/3'), 3333);
      expect(AmountCalculator.evaluateToPaise('200/3'), 6667);
      expect(AmountCalculator.evaluateToPaise('12.50+7.25+'), 1975);
      expect(AmountCalculator.evaluateToPaise('10/0'), isNull);
      expect(AmountCalculator.evaluateToPaise('10.25*4'), 4100);
      expect(AmountCalculator.paiseToExpression(136850), '1368.5');
      expect(AmountCalculator.paiseToExpression(50000), '500');
    });
  });

  group('MoneyCalculator', () {
    final accounts = [
      const MoneyAccount(id: 'cash', name: 'Cash', openingBalancePaise: 100000),
      const MoneyAccount(id: 'upi', name: 'UPI', openingBalancePaise: 50000),
    ];
    final txs = [
      MoneyTransaction(
        id: '1',
        type: TransactionType.income,
        amountPaise: 500000,
        accountId: 'cash',
        categoryId: 'inc_pocket',
        categoryName: 'Pocket money',
        note: '',
        date: DateTime(2026, 12, 1),
      ),
      MoneyTransaction(
        id: '2',
        type: TransactionType.expense,
        amountPaise: 10000,
        accountId: 'cash',
        categoryId: 'exp_food',
        categoryName: 'Food',
        note: 'Lunch',
        date: DateTime(2026, 12, 5),
      ),
      MoneyTransaction(
        id: '3',
        type: TransactionType.expense,
        amountPaise: 10000,
        accountId: 'upi',
        categoryId: 'exp_travel',
        categoryName: 'Travel',
        note: 'Bus',
        date: DateTime(2026, 12, 6),
      ),
      MoneyTransaction(
        id: '4',
        type: TransactionType.expense,
        amountPaise: 10000,
        accountId: 'upi',
        categoryId: 'exp_bills',
        categoryName: 'Bills',
        note: 'Sim',
        date: DateTime(2026, 12, 7),
      ),
      MoneyTransaction(
        id: '5',
        type: TransactionType.transfer,
        amountPaise: 20000,
        accountId: 'cash',
        toAccountId: 'upi',
        categoryName: 'Transfer',
        note: 'Top up',
        date: DateTime(2026, 12, 8),
      ),
    ];

    test('computes account balances accurately including transfers', () {
      final balances = MoneyCalculator.computeAccountBalances(
        accounts: accounts,
        transactions: txs,
      );
      // cash: 1000 + 5000 - 100 - 200 = 5700
      expect(balances['cash'], 570000);
      // upi: 500 - 100 - 100 + 200 = 500
      expect(balances['upi'], 50000);
      expect(
        MoneyCalculator.computeTotalBalancePaise(
          accounts: accounts,
          transactions: txs,
        ),
        620000,
      );
    });

    test('excludes transfers from month summary and sums category percents to 100', () {
      final summary = MoneyCalculator.computeMonthSummary(
        transactions: txs,
        year: 2026,
        month: 12,
      );
      expect(summary.incomePaise, 500000);
      expect(summary.spentPaise, 30000);
      expect(summary.netPaise, 470000);
      final totalPercent = summary.expenseBreakdown.fold<int>(
        0,
        (sum, c) => sum + c.percent,
      );
      expect(totalPercent, 100);
    });

    test('computes integer budget health thresholds (80% warning, 100% over)', () {
      expect(MoneyCalculator.budgetHealth(7999, 10000), BudgetHealth.ok);
      expect(MoneyCalculator.budgetHealth(8000, 10000), BudgetHealth.warning);
      expect(MoneyCalculator.budgetHealth(10000, 10000), BudgetHealth.over);
      expect(MoneyCalculator.budgetHealth(12000, 10000), BudgetHealth.over);
    });
  });
}
