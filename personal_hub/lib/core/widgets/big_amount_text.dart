import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/theme/app_text_styles.dart';
import 'package:personal_hub/core/utils/money_helpers.dart';

enum AmountTone { neutral, income, expense }

/// Displays integer paise with Indian grouping and tabular figures.
/// Pairs green/red with explicit +/- signs so color is never the sole cue.
class BigAmountText extends StatelessWidget {
  const BigAmountText({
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
    final theme = Theme.of(context);
    final baseStyle = style ?? theme.textTheme.displaySmall;

    final resolvedColor = colorOverride ??
        switch (tone) {
          AmountTone.income => AppColors.incomeGreen,
          AmountTone.expense => AppColors.expenseRed,
          AmountTone.neutral => baseStyle?.color,
        };

    final text = showSign
        ? MoneyHelpers.formatSignedPaise(
            paise,
            isPositive: tone == AmountTone.income,
            symbol: currencySymbol,
          )
        : MoneyHelpers.formatPaise(paise, symbol: currencySymbol);

    return Text(
      text,
      style: AppTextStyles.tabularAmount(baseStyle, color: resolvedColor),
    );
  }
}
