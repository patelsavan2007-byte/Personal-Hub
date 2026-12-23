import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/icon_registry.dart';

/// Material icon grid picker using [IconRegistry] keys (zero emojis).
class IconPicker extends StatelessWidget {
  const IconPicker({
    super.key,
    required this.selectedIconCode,
    required this.onChanged,
    this.accentColor,
    this.icons,
  });

  final int selectedIconCode;
  final ValueChanged<int> onChanged;
  final Color? accentColor;
  final List<IconData>? icons;

  @override
  Widget build(BuildContext context) {
    final activeColor = accentColor ?? AppColors.accent(context);
    final items = icons ?? IconRegistry.allIcons;

    return Wrap(
      spacing: AppConstants.space8,
      runSpacing: AppConstants.space8,
      children: items.map((icon) {
        final isSelected = icon.codePoint == selectedIconCode;
        return InkWell(
          onTap: () => onChanged(icon.codePoint),
          borderRadius: BorderRadius.circular(AppConstants.cardRadius),
          child: AnimatedContainer(
            duration: AppConstants.animDuration,
            width: AppConstants.minTapTarget,
            height: AppConstants.minTapTarget,
            decoration: BoxDecoration(
              color: isSelected
                  ? activeColor.withValues(alpha: 0.16)
                  : Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(AppConstants.cardRadius),
              border: Border.all(
                color: isSelected ? activeColor : AppColors.divider(context),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Icon(
              icon,
              color: isSelected ? activeColor : AppColors.secondaryText(context),
            ),
          ),
        );
      }).toList(),
    );
  }
}
