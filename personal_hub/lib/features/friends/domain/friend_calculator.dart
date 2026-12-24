import 'package:personal_hub/core/utils/csv_codec.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';
import 'package:personal_hub/features/friends/data/models/friend_models.dart';

class SettlementValidation {
  const SettlementValidation({
    required this.isValid,
    this.entryType,
    this.errorMessage,
  });

  final bool isValid;
  final FriendEntryType? entryType;
  final String? errorMessage;
}

class RunningBalanceRow {
  const RunningBalanceRow({
    required this.entry,
    required this.deltaPaise,
    required this.runningBalancePaise,
  });

  final FriendEntry entry;
  final int deltaPaise;
  final int runningBalancePaise;
}

/// Pure ledger math, running balances, settlement validation, and CSV statement export.
abstract final class FriendCalculator {
  /// The payer keeps the remainder so the shares add up to the exact bill.
  static ({int mine, int each}) splitBill(int totalPaise, int friendCount) {
    if (friendCount < 1 || totalPaise < friendCount + 1) {
      throw ArgumentError('Each person needs a positive share.');
    }
    final each = totalPaise ~/ (friendCount + 1);
    return (mine: totalPaise - each * friendCount, each: each);
  }

  static int deltaForEntry(FriendEntry entry) {
    return switch (entry.type) {
      FriendEntryType.gave => entry.amountPaise,
      FriendEntryType.took => -entry.amountPaise,
      FriendEntryType.received => -entry.amountPaise,
      FriendEntryType.paid => entry.amountPaise,
    };
  }

  /// Positive = friend owes me; Negative = I owe friend; 0 = settled.
  /// Formula: sum(gave) - sum(took) - sum(received) + sum(paid).
  static int computeNetBalancePaise(List<FriendEntry> entries) {
    var net = 0;
    for (final entry in entries) {
      net += deltaForEntry(entry);
    }
    return net;
  }

  /// Builds chronological running balance rows (oldest first).
  static List<RunningBalanceRow> computeRunningBalances(
    List<FriendEntry> entries,
  ) {
    final ordered = List<FriendEntry>.from(entries)
      ..sort((a, b) => a.date.compareTo(b.date));
    var running = 0;
    final rows = <RunningBalanceRow>[];
    for (final e in ordered) {
      final delta = deltaForEntry(e);
      running += delta;
      rows.add(
        RunningBalanceRow(
          entry: e,
          deltaPaise: delta,
          runningBalancePaise: running,
        ),
      );
    }
    return rows;
  }

  static ({int youWillGetPaise, int youWillGivePaise}) computeTotals(
    Map<String, int> netByFriend,
  ) {
    var willGet = 0;
    var willGive = 0;
    for (final net in netByFriend.values) {
      if (net > 0) {
        willGet += net;
      } else if (net < 0) {
        willGive += net.abs();
      }
    }
    return (youWillGetPaise: willGet, youWillGivePaise: willGive);
  }

  static SettlementValidation validateSettlement({
    required int currentNetPaise,
    required int settlementAmountPaise,
  }) {
    if (currentNetPaise == 0) {
      return const SettlementValidation(
        isValid: false,
        errorMessage: 'Already settled with this friend.',
      );
    }
    if (settlementAmountPaise <= 0) {
      return const SettlementValidation(
        isValid: false,
        errorMessage: 'Enter an amount greater than 0.',
      );
    }
    if (settlementAmountPaise > currentNetPaise.abs()) {
      return const SettlementValidation(
        isValid: false,
        errorMessage: 'Settlement cannot be more than the outstanding balance.',
      );
    }
    return SettlementValidation(
      isValid: true,
      entryType: currentNetPaise > 0
          ? FriendEntryType.received
          : FriendEntryType.paid,
    );
  }

  static String buildReminderMessage({
    required String friendName,
    required int netBalancePaise,
    required String currencySymbol,
  }) {
    final amount = MoneyHelpers.formatPaise(
      netBalancePaise.abs(),
      symbol: currencySymbol,
    );
    if (netBalancePaise > 0) {
      return 'Hi $friendName, a reminder that $amount is pending in my ledger.';
    } else if (netBalancePaise < 0) {
      return 'Hi $friendName, noting that I owe you $amount. I will settle up soon.';
    }
    return 'Hi $friendName, our ledger balance is settled.';
  }

  /// Exports a friend's statement as RFC 4180 CSV with a running balance column.
  static String buildStatementCsv({
    required Friend friend,
    required List<FriendEntry> entries,
  }) {
    final runningRows = computeRunningBalances(entries);
    final rows = <List<String>>[
      ['date', 'friend', 'type', 'amount', 'delta', 'running_balance', 'note'],
      for (final r in runningRows)
        [
          DateHelpers.formatIsoWithOffset(r.entry.date),
          friend.name,
          r.entry.type.label,
          MoneyHelpers.formatRupeesPlain(r.entry.amountPaise),
          MoneyHelpers.formatRupeesPlain(r.deltaPaise),
          MoneyHelpers.formatRupeesPlain(r.runningBalancePaise),
          r.entry.note,
        ],
    ];
    return CsvCodec.encode(rows, rawNumericColumns: {3, 4, 5});
  }
}
