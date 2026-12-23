import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/widgets/amount_text.dart';

class SummaryItem {
  const SummaryItem({
    required this.label,
    required this.paise,
    this.tone = AmountTone.neutral,
    this.showSign = false,
  });

  final String label;
  final int paise;
  final AmountTone tone;
  final bool showSign;
}

/// Horizontal 2- or 3-column summary row separated by subtle vertical dividers.
class SummaryRow extends StatelessWidget {
  const SummaryRow({
    super.key,
    required this.items,
    this.currencySymbol = AppConstants.defaultCurrencySymbol,
    this.bordered = true,
  });

  final List<SummaryItem> items;
  final String currencySymbol;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final divider = AppColors.divider(context);

    final row = Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0)
            Container(width: 1, height: 34, color: divider),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.space8,
                vertical: AppConstants.space8,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    items[i].label,
                    style: theme.textTheme.labelSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AmountText(
                      paise: items[i].paise,
                      tone: items[i].tone,
                      showSign: items[i].showSign,
                      currencySymbol: currencySymbol,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );

    if (!bordered) return row;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius),
        border: Border.all(color: divider, width: 1),
      ),
      child: row,
    );
  }
}
