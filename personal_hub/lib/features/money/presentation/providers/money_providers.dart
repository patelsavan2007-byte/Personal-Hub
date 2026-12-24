import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/migration/domain/schema_v2_defaults.dart';
import 'package:personal_hub/features/money/data/khatabook_importer.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';
import 'package:personal_hub/features/money/data/money_repository.dart';
import 'package:personal_hub/features/money/domain/money_calculator.dart';

final moneyRepositoryProvider = Provider<MoneyRepository>(
  (ref) => FirestoreMoneyRepository(ref.watch(firestoreProvider)),
);

final khatabookImporterProvider = Provider<KhatabookImporter>(
  (ref) => KhatabookImporter(ref.watch(firestoreProvider)),
);

final khatabookAutoImportProvider = FutureProvider<KhatabookImportResult?>((
  ref,
) async {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) return null;
  if (user.email?.toLowerCase() != KhatabookImporter.targetOwnerEmail) {
    return null;
  }
  return ref.read(khatabookImporterProvider).importForUser(uid: user.uid);
});

final accountsStreamProvider = StreamProvider<List<MoneyAccount>>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(moneyRepositoryProvider).watchAccounts(uid);
});

// Fixed payment methods use the original IDs so historical records still match.
const spendingAccounts = [
  MoneyAccount(id: SchemaV2Defaults.cashAccountId, name: 'Cash'),
  MoneyAccount(
    id: SchemaV2Defaults.upiAccountId,
    name: 'UPI',
    type: AccountType.upi,
    iconKey: 'qr_code',
    colorValue: SchemaV2Defaults.defaultTeal,
  ),
];

final categoriesStreamProvider = StreamProvider<List<MoneyCategory>>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(moneyRepositoryProvider).watchCategories(uid);
});

final transactionsStreamProvider = StreamProvider<List<MoneyTransaction>>((
  ref,
) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(moneyRepositoryProvider).watchTransactions(uid);
});

class SelectedMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  void setMonth(DateTime date) => state = DateTime(date.year, date.month);
  void previousMonth() => state = DateTime(state.year, state.month - 1);
  void nextMonth() => state = DateTime(state.year, state.month + 1);
}

final selectedMonthProvider = NotifierProvider<SelectedMonthNotifier, DateTime>(
  SelectedMonthNotifier.new,
);

/// Optional filters applied in Records tab (also set when tapping a category in Analysis).
class RecordsFilterState {
  const RecordsFilterState({
    this.type,
    this.accountId,
    this.categoryId,
    this.search = '',
  });

  final TransactionType? type;
  final String? accountId;
  final String? categoryId;
  final String search;

  bool get hasActiveFilters =>
      type != null ||
      accountId != null ||
      categoryId != null ||
      search.isNotEmpty;

  RecordsFilterState copyWith({
    TransactionType? type,
    bool clearType = false,
    String? accountId,
    bool clearAccount = false,
    String? categoryId,
    bool clearCategory = false,
    String? search,
  }) {
    return RecordsFilterState(
      type: clearType ? null : (type ?? this.type),
      accountId: clearAccount ? null : (accountId ?? this.accountId),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      search: search ?? this.search,
    );
  }
}

class RecordsFilterNotifier extends Notifier<RecordsFilterState> {
  @override
  RecordsFilterState build() => const RecordsFilterState();

  void update(RecordsFilterState next) => state = next;
  void clear() => state = const RecordsFilterState();
}

final recordsFilterProvider =
    NotifierProvider<RecordsFilterNotifier, RecordsFilterState>(
      RecordsFilterNotifier.new,
    );

/// Active Money top tab index (0=Records, 1=Friends, 2=Analysis, 3=Categories).
class MoneyTabIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setIndex(int index) => state = index;
}

final moneyTabIndexProvider = NotifierProvider<MoneyTabIndexNotifier, int>(
  MoneyTabIndexNotifier.new,
);

/// Computed balance per account id (opening + income - expense +/- transfers).
final accountBalancesProvider = Provider<Map<String, int>>((ref) {
  final accounts = ref.watch(accountsStreamProvider).asData?.value ?? const [];
  final txs = ref.watch(transactionsStreamProvider).asData?.value ?? const [];
  return MoneyCalculator.computeAccountBalances(
    accounts: accounts,
    transactions: txs,
  );
});

/// Total balance across all non-archived accounts.
final currentBalancePaiseProvider = Provider<int>((ref) {
  final accounts = ref.watch(accountsStreamProvider).asData?.value ?? const [];
  final txs = ref.watch(transactionsStreamProvider).asData?.value ?? const [];
  return MoneyCalculator.computeTotalBalancePaise(
    accounts: accounts,
    transactions: txs,
  );
});

final selectedMonthSummaryProvider = Provider<MonthSummary>((ref) {
  final month = ref.watch(selectedMonthProvider);
  final txs = ref.watch(transactionsStreamProvider).asData?.value ?? const [];
  return MoneyCalculator.computeMonthSummary(
    transactions: txs,
    year: month.year,
    month: month.month,
  );
});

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

  Future<AppFailure?> saveAccount(MoneyAccount account) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return const AppFailure(message: 'Please sign in first.');
    try {
      await ref.read(moneyRepositoryProvider).saveAccount(uid, account);
      return null;
    } catch (e) {
      return FailureMapper.fromException(e);
    }
  }

  Future<bool> archiveOrDeleteAccount(String accountId) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return false;
    final repo = ref.read(moneyRepositoryProvider);
    final used = await repo.accountHasTransactions(uid, accountId);
    if (used) {
      await repo.setAccountArchived(uid, accountId, true);
      return true; // archived instead of deleted
    }
    await repo.deleteAccount(uid, accountId);
    return false;
  }

  Future<({String? id, AppFailure? error})> saveCategory(
    MoneyCategory category,
  ) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) {
      return (
        id: null,
        error: const AppFailure(message: 'Please sign in first.'),
      );
    }
    try {
      final id = await ref
          .read(moneyRepositoryProvider)
          .saveCategory(uid, category);
      return (id: id, error: null);
    } catch (e) {
      return (id: null, error: FailureMapper.fromException(e));
    }
  }

  Future<bool> archiveOrDeleteCategory(String categoryId) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return false;
    final repo = ref.read(moneyRepositoryProvider);
    final used = await repo.categoryHasTransactions(uid, categoryId);
    if (used) {
      await repo.setCategoryArchived(uid, categoryId, true);
      return true;
    }
    await repo.deleteCategory(uid, categoryId);
    return false;
  }

  Future<void> reorderCategories(List<MoneyCategory> ordered) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    await ref.read(moneyRepositoryProvider).reorderCategories(uid, ordered);
  }

  Future<KhatabookImportResult> importKhatabookNow() async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) {
      throw const AppFailure(message: 'Please sign in first.');
    }
    state = const AsyncLoading();
    try {
      final result = await ref
          .read(khatabookImporterProvider)
          .importForUser(uid: uid, force: true);
      state = const AsyncData(null);
      return result;
    } catch (e, stack) {
      state = AsyncError(FailureMapper.fromException(e), stack);
      rethrow;
    }
  }
}

final moneyControllerProvider = AsyncNotifierProvider<MoneyController, void>(
  MoneyController.new,
);
