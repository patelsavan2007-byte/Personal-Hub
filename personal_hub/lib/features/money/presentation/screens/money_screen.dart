import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';

enum _MoneySegment { spending, friends }

/// Phase 1 shell for Money, including the Spending | Friends segmented toggle.
class MoneyScreen extends StatefulWidget {
  const MoneyScreen({super.key});

  @override
  State<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends State<MoneyScreen> {
  _MoneySegment _segment = _MoneySegment.spending;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Money')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.space16,
              vertical: AppConstants.space8,
            ),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<_MoneySegment>(
                segments: const [
                  ButtonSegment(
                    value: _MoneySegment.spending,
                    label: Text('Spending'),
                    icon: Icon(Icons.account_balance_wallet_outlined),
                  ),
                  ButtonSegment(
                    value: _MoneySegment.friends,
                    label: Text('Friends'),
                    icon: Icon(Icons.people_outline_rounded),
                  ),
                ],
                selected: {_segment},
                onSelectionChanged: (selection) {
                  setState(() => _segment = selection.first);
                },
              ),
            ),
          ),
          Expanded(
            child: _segment == _MoneySegment.spending
                ? const EmptyState(
                    icon: Icons.account_balance_wallet_outlined,
                    accentColor: AppColors.moneyTint,
                    message: 'No transactions yet. Add your first expense.',
                  )
                : const EmptyState(
                    icon: Icons.people_outline_rounded,
                    accentColor: AppColors.friendsTint,
                    message: 'Track who owes whom in the Friends Ledger.',
                  ),
          ),
        ],
      ),
    );
  }
}
