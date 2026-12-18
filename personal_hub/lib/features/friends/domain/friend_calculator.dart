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

/// Pure ledger math & settlement validation (unit-testable without Firebase).
abstract final class FriendCalculator {
  /// Positive = friend owes me; Negative = I owe friend; 0 = settled.
  /// Formula: sum(gave) - sum(took) - sum(received) + sum(paid).
  static int computeNetBalancePaise(List<FriendEntry> entries) {
    var net = 0;
    for (final entry in entries) {
      switch (entry.type) {
        case FriendEntryType.gave:
          net += entry.amountPaise;
        case FriendEntryType.took:
          net -= entry.amountPaise;
        case FriendEntryType.received:
          net -= entry.amountPaise;
        case FriendEntryType.paid:
          net += entry.amountPaise;
      }
    }
    return net;
  }

  /// Computes aggregate totals across all friends for Money & Home cards.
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

  /// Validates a full or partial settlement against the current net balance.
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

  /// Builds a polite balance reminder message for sharing.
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
      return 'Hi $friendName, a gentle reminder about $amount pending in my Personal Hub ledger. Thank you!';
    } else if (netBalancePaise < 0) {
      return 'Hi $friendName, just noting that I owe you $amount. I will settle up soon!';
    }
    return 'Hi $friendName, we are all settled up!';
  }
}
