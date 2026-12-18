import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';
import 'package:personal_hub/features/money/data/money_repository.dart';
import 'package:personal_hub/features/money/domain/money_calculator.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

final moneyRepositoryProvider = Provider<MoneyRepository>(
  (ref) => FirestoreMoneyRepository(ref.watch(firestoreProvider)),
);

final categoriesStreamProvider = StreamProvider<List<MoneyCategory>>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(moneyRepositoryProvider).watchCategories(uid);
});

final transactionsStreamProvider = StreamProvider<List<MoneyTransaction>>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(moneyRepositoryProvider).watchTransactions(uid);
});

/// Selected month shown on the Money tab (defaults to current month).
class SelectedMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  void previousMonth() => state = DateTime(state.year, state.month - 1);
  void nextMonth() => state = DateTime(state.year, state.month + 1);
}

final selectedMonthProvider = NotifierProvider<SelectedMonthNotifier, DateTime>(
  SelectedMonthNotifier.new,
);

/// Current balance across all time: openingBalancePaise + income - expense.
final currentBalancePaiseProvider = Provider<int>((ref) {
  final opening =
      ref.watch(userProfileProvider).asData?.value?.openingBalancePaise ?? 0;
  final txs = ref.watch(transactionsStreamProvider).asData?.value ?? const [];
  return MoneyCalculator.computeCurrentBalancePaise(
    openingBalancePaise: opening,
    transactions: txs,
  );
});

/// Summary for the currently selected month in MoneyScreen.
final selectedMonthSummaryProvider = Provider<MonthSummary>((ref) {
  final month = ref.watch(selectedMonthProvider);
  final txs = ref.watch(transactionsStreamProvider).asData?.value ?? const [];
  return MoneyCalculator.computeMonthSummary(
    transactions: txs,
    year: month.year,
    month: month.month,
  );
});

/// Summary for the current calendar month (used by Home Dashboard).
final currentMonthSummaryProvider = Provider<MonthSummary>((ref) {
  final now = DateTime.now();
  final txs = ref.watch(transactionsStreamProvider).asData?.value ?? const [];
  return MoneyCalculator.computeMonthSummary(
    transactions: txs,
    year: now.year,
    month: now.month,
  );
});

class MoneyController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<AppFailure?> saveTransaction(MoneyTransaction tx) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return const AppFailure(message: 'Please sign in first.');
    state = const AsyncLoading();
    try {
      await ref.read(moneyRepositoryProvider).saveTransaction(uid, tx);
      state = const AsyncData(null);
      return null;
    } catch (e) {
      final failure = FailureMapper.fromException(e);
      state = AsyncError(failure, StackTrace.current);
      return failure;
    }
  }

  Future<void> deleteTransaction(String txId) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    await ref.read(moneyRepositoryProvider).deleteTransaction(uid, txId);
  }

  Future<void> restoreTransaction(MoneyTransaction tx) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    await ref.read(moneyRepositoryProvider).restoreTransaction(uid, tx);
  }
}

final moneyControllerProvider = AsyncNotifierProvider<MoneyController, void>(
  MoneyController.new,
);
