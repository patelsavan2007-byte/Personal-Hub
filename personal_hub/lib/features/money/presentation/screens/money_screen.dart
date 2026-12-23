import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/widgets/offline_chip.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/money/data/khatabook_importer.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/money/presentation/widgets/accounts_tab.dart';
import 'package:personal_hub/features/money/presentation/widgets/analysis_tab.dart';
import 'package:personal_hub/features/money/presentation/widgets/budgets_tab.dart';
import 'package:personal_hub/features/money/presentation/widgets/categories_tab.dart';
import 'package:personal_hub/features/money/presentation/widgets/records_tab.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

/// Money workspace with 5 top scrollable tabs: Records, Analysis, Budgets, Accounts, Categories.
class MoneyScreen extends ConsumerStatefulWidget {
  const MoneyScreen({super.key});

  @override
  ConsumerState<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends ConsumerState<MoneyScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: ref.read(moneyTabIndexProvider),
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        ref.read(moneyTabIndexProvider.notifier).setIndex(_tabController.index);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeIndex = ref.watch(moneyTabIndexProvider);
    if (_tabController.index != activeIndex) {
      _tabController.animateTo(activeIndex);
    }

    final user = ref.watch(authStateProvider).asData?.value;
    final isOwnerEmail =
        user?.email?.toLowerCase() == KhatabookImporter.targetOwnerEmail;
    ref.watch(khatabookAutoImportProvider);
    final isOffline = ref.watch(isOfflineOrPendingProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Money'),
        actions: [
          if (isOffline)
            const Padding(
              padding: EdgeInsets.only(right: 4),
              child: Center(child: OfflineChip()),
            ),
          if (isOwnerEmail)
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'import_khata') {
                  final res = await ref
                      .read(moneyControllerProvider.notifier)
                      .importKhatabookNow();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Imported ${res.transactionsImported} records.',
                      ),
                    ),
                  );
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'import_khata',
                  child: Text('Re-import Khatabook CSV'),
                ),
              ],
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(text: 'Records'),
            Tab(text: 'Analysis'),
            Tab(text: 'Budgets'),
            Tab(text: 'Accounts'),
            Tab(text: 'Categories'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          RecordsTab(),
          AnalysisTab(),
          BudgetsTab(),
          AccountsTab(),
          CategoriesTab(),
        ],
      ),
    );
  }
}
