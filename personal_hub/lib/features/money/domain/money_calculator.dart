import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';

enum BudgetHealth { ok, warning, over }

class CategorySummary {
  const CategorySummary({
    required this.categoryId,
    required this.category,
    required this.totalPaise,
    required this.percent,
    required this.ratio,
  });

  final String categoryId;
  final String category;
  final int totalPaise;
  final int percent; // Integer percent using largest-remainder so items sum to 100.
  final double ratio; // 0..1 visual bar fraction only.
}

class MonthSummary {
  const MonthSummary({
    required this.spentPaise,
    required this.incomePaise,
    required this.transactions,
    required this.expenseBreakdown,
    required this.incomeBreakdown,
  });

  final int spentPaise;
  final int incomePaise;
  final List<MoneyTransaction> transactions;
  final List<CategorySummary> expenseBreakdown;
  final List<CategorySummary> incomeBreakdown;

  List<CategorySummary> get categoryBreakdown => expenseBreakdown;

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

/// Pure integer-paise balance, summary, transfer, and budget math.
abstract final class MoneyCalculator {
  /// Returns current balance per account id:
  /// opening + income - expense + transfers in - transfers out.
  static Map<String, int> computeAccountBalances({
    required List<MoneyAccount> accounts,
    required List<MoneyTransaction> transactions,
  }) {
    final balances = <String, int>{
      for (final a in accounts) a.id: a.openingBalancePaise,
    };
    for (final tx in transactions) {
      switch (tx.type) {
        case TransactionType.income:
          balances[tx.accountId] = (balances[tx.accountId] ?? 0) + tx.amountPaise;
        case TransactionType.expense:
          balances[tx.accountId] = (balances[tx.accountId] ?? 0) - tx.amountPaise;
        case TransactionType.transfer:
          balances[tx.accountId] = (balances[tx.accountId] ?? 0) - tx.amountPaise;
          final toId = tx.toAccountId;
          if (toId != null && toId.isNotEmpty) {
            balances[toId] = (balances[toId] ?? 0) + tx.amountPaise;
          }
      }
    }
    return balances;
  }

  /// Sum of non-archived accounts.
  static int computeTotalBalancePaise({
    required List<MoneyAccount> accounts,
    required List<MoneyTransaction> transactions,
  }) {
    final balances = computeAccountBalances(
      accounts: accounts,
      transactions: transactions,
    );
    var total = 0;
    for (final a in accounts) {
      if (!a.archived) total += balances[a.id] ?? 0;
    }
    return total;
  }

  /// Legacy single-balance helper (ignores transfers for net total).
  static int computeCurrentBalancePaise({
    required int openingBalancePaise,
    required List<MoneyTransaction> transactions,
  }) {
    var balance = openingBalancePaise;
    for (final tx in transactions) {
      if (tx.type == TransactionType.income) {
        balance += tx.amountPaise;
      } else if (tx.type == TransactionType.expense) {
        balance -= tx.amountPaise;
      }
    }
    return balance;
  }

  /// Computes monthly summary (transfers excluded from expense and income totals).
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
    final expTotals = <String, ({String name, int paise})>{};
    final incTotals = <String, ({String name, int paise})>{};

    for (final tx in monthTx) {
      if (tx.type == TransactionType.income) {
        income += tx.amountPaise;
        final key = tx.categoryId.isNotEmpty ? tx.categoryId : tx.categoryName;
        final prev = incTotals[key];
        incTotals[key] = (
          name: tx.categoryName,
          paise: (prev?.paise ?? 0) + tx.amountPaise,
        );
      } else if (tx.type == TransactionType.expense) {
        spent += tx.amountPaise;
        final key = tx.categoryId.isNotEmpty ? tx.categoryId : tx.categoryName;
        final prev = expTotals[key];
        expTotals[key] = (
          name: tx.categoryName,
          paise: (prev?.paise ?? 0) + tx.amountPaise,
        );
      }
    }

    return MonthSummary(
      spentPaise: spent,
      incomePaise: income,
      transactions: monthTx,
      expenseBreakdown: _buildBreakdown(expTotals, spent),
      incomeBreakdown: _buildBreakdown(incTotals, income),
    );
  }

  /// Largest-remainder integer percentage allocation so non-empty items sum to 100.
  static List<CategorySummary> _buildBreakdown(
    Map<String, ({String name, int paise})> totals,
    int grandTotal,
  ) {
    if (totals.isEmpty || grandTotal <= 0) return const [];
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.paise.compareTo(a.value.paise));

    final floors = <int>[];
    final remainders = <({int index, int rem})>[];
    var sumFloors = 0;

    for (var i = 0; i < entries.length; i++) {
      final numer = entries[i].value.paise * 100;
      final q = numer ~/ grandTotal;
      final r = numer % grandTotal;
      floors.add(q);
      remainders.add((index: i, rem: r));
      sumFloors += q;
    }

    final leftover = 100 - sumFloors;
    remainders.sort((a, b) => b.rem.compareTo(a.rem));
    for (var i = 0; i < leftover && i < remainders.length; i++) {
      floors[remainders[i].index] += 1;
    }

    return [
      for (var i = 0; i < entries.length; i++)
        CategorySummary(
          categoryId: entries[i].key,
          category: entries[i].value.name,
          totalPaise: entries[i].value.paise,
          percent: floors[i],
          ratio: entries[i].value.paise / grandTotal,
        ),
    ];
  }

  /// Integer-only budget health check: warning at 80%, over at 100%.
  static BudgetHealth budgetHealth(int spentPaise, int budgetPaise) {
    if (budgetPaise <= 0) return BudgetHealth.ok;
    if (spentPaise >= budgetPaise) return BudgetHealth.over;
    if (spentPaise * 100 >= budgetPaise * 80) return BudgetHealth.warning;
    return BudgetHealth.ok;
  }

  /// Filters transactions client-side for the Records view.
  static List<MoneyTransaction> filterTransactions(
    List<MoneyTransaction> source, {
    TransactionType? type,
    String? accountId,
    String? categoryId,
    String search = '',
  }) {
    final q = search.trim().toLowerCase();
    return source.where((tx) {
      if (type != null && tx.type != type) return false;
      if (accountId != null &&
          tx.accountId != accountId &&
          tx.toAccountId != accountId) {
        return false;
      }
      if (categoryId != null &&
          tx.categoryId != categoryId &&
          tx.categoryName != categoryId) {
        return false;
      }
      if (q.isNotEmpty) {
        final hay = '${tx.categoryName} ${tx.note}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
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
        if (tx.type == TransactionType.income) {
          net += tx.amountPaise;
        } else if (tx.type == TransactionType.expense) {
          net -= tx.amountPaise;
        }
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
