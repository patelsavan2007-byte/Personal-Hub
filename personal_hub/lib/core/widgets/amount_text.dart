import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/theme/app_text_styles.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';

enum AmountTone { neutral, income, expense, warning }

/// Displays integer paise with en_IN grouping, two decimals, tabular figures,
/// and explicit + or - sign so color is never the sole cue.
class AmountText extends StatelessWidget {
  const AmountText({
    super.key,
    required this.paise,
    this.tone = AmountTone.neutral,
    this.showSign = false,
    this.currencySymbol = AppConstants.defaultCurrencySymbol,
    this.style,
    this.colorOverride,
  });

  final int paise;
  final AmountTone tone;
  final bool showSign;
  final String currencySymbol;
  final TextStyle? style;
  final Color? colorOverride;

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? Theme.of(context).textTheme.bodyMedium;
    final resolvedColor = colorOverride ??
        switch (tone) {
          AmountTone.income => AppColors.income(context),
          AmountTone.expense => AppColors.expense(context),
          AmountTone.warning => AppColors.warning(context),
          AmountTone.neutral => baseStyle?.color,
        };

    final text = showSign
        ? MoneyHelpers.formatSignedPaise(
            paise,
            isPositive: tone == AmountTone.income ||
                (tone == AmountTone.neutral && paise >= 0),
            symbol: currencySymbol,
          )
        : MoneyHelpers.formatPaise(paise, symbol: currencySymbol);

    return Text(
      text,
      style: AppTextStyles.tabularAmount(baseStyle, color: resolvedColor),
    );
  }
}
