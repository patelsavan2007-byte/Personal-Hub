import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';

class CategorySummary {
  const CategorySummary({
    required this.category,
    required this.totalPaise,
    required this.ratio,
  });

  final String category;
  final int totalPaise;
  final double ratio; // 0..1 visual bar proportion only (money math stays int!)
}

class MonthSummary {
  const MonthSummary({
    required this.spentPaise,
    required this.incomePaise,
    required this.transactions,
    required this.categoryBreakdown,
  });

  final int spentPaise;
  final int incomePaise;
  final List<MoneyTransaction> transactions;
  final List<CategorySummary> categoryBreakdown;

  int get netPaise => incomePaise - spentPaise;
}

class DayTransactionGroup {
  const DayTransactionGroup({
    required this.dateKey,
    required this.date,
    required this.items,
    required this.netPaise,
  });

  final String dateKey;
  final DateTime date;
  final List<MoneyTransaction> items;
  final int netPaise;
}

/// Pure integer-paise balance and summary calculations.
abstract final class MoneyCalculator {
  static int computeCurrentBalancePaise({
    required int openingBalancePaise,
    required List<MoneyTransaction> transactions,
  }) {
    var balance = openingBalancePaise;
    for (final tx in transactions) {
      if (tx.type == TransactionType.income) {
        balance += tx.amountPaise;
      } else {
        balance -= tx.amountPaise;
      }
    }
    return balance;
  }

  static MonthSummary computeMonthSummary({
    required List<MoneyTransaction> transactions,
    required int year,
    required int month,
  }) {
    final monthTx = transactions
        .where((tx) => tx.date.year == year && tx.date.month == month)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    var spent = 0;
    var income = 0;
    final categoryTotals = <String, int>{};

    for (final tx in monthTx) {
      if (tx.type == TransactionType.income) {
        income += tx.amountPaise;
      } else {
        spent += tx.amountPaise;
        categoryTotals[tx.category] =
            (categoryTotals[tx.category] ?? 0) + tx.amountPaise;
      }
    }

    final sortedEntries = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final breakdown = sortedEntries
        .map(
          (entry) => CategorySummary(
            category: entry.key,
            totalPaise: entry.value,
            ratio: spent == 0 ? 0.0 : entry.value / spent,
          ),
        )
        .toList();

    return MonthSummary(
      spentPaise: spent,
      incomePaise: income,
      transactions: monthTx,
      categoryBreakdown: breakdown,
    );
  }

  static List<DayTransactionGroup> groupByDay(List<MoneyTransaction> transactions) {
    final groups = <String, List<MoneyTransaction>>{};
    for (final tx in transactions) {
      final key = DateHelpers.toIsoDay(tx.date);
      groups.putIfAbsent(key, () => []).add(tx);
    }

    final keys = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    return keys.map((key) {
      final items = groups[key]!..sort((a, b) => b.date.compareTo(a.date));
      var net = 0;
      for (final tx in items) {
        net += tx.type == TransactionType.income ? tx.amountPaise : -tx.amountPaise;
      }
      return DayTransactionGroup(
        dateKey: key,
        date: DateHelpers.dateOnly(items.first.date),
        items: items,
        netPaise: net,
      );
    }).toList();
  }
}
