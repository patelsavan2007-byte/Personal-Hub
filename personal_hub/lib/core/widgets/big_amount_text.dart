export 'amount_text.dart';

import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/widgets/amount_text.dart';

/// Convenience wrapper rendering [AmountText] with the large amount style.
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
    return AmountText(
      paise: paise,
      tone: tone,
      showSign: showSign,
      currencySymbol: currencySymbol,
      style: style ?? Theme.of(context).textTheme.displaySmall,
      colorOverride: colorOverride,
    );
  }
}
