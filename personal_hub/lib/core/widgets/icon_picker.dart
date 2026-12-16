import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';

/// Curated rounded Material icons for habits, categories, and note folders.
class IconPicker extends StatelessWidget {
  const IconPicker({
    super.key,
    required this.selectedIconCode,
    required this.onChanged,
    this.accentColor,
    this.icons = defaultIcons,
  });

  final int selectedIconCode;
  final ValueChanged<int> onChanged;
  final Color? accentColor;
  final List<IconData> icons;

  static const List<IconData> defaultIcons = [
    Icons.water_drop_rounded,
    Icons.fitness_center_rounded,
    Icons.menu_book_rounded,
    Icons.self_improvement_rounded,
    Icons.directions_run_rounded,
    Icons.bedtime_rounded,
    Icons.code_rounded,
    Icons.restaurant_rounded,
    Icons.directions_bus_rounded,
    Icons.shopping_bag_rounded,
    Icons.receipt_long_rounded,
    Icons.school_rounded,
    Icons.favorite_rounded,
    Icons.folder_rounded,
    Icons.work_rounded,
    Icons.star_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeColor = accentColor ?? theme.colorScheme.primary;

    return Wrap(
      spacing: AppConstants.space8,
      runSpacing: AppConstants.space8,
      children: icons.map((icon) {
        final isSelected = icon.codePoint == selectedIconCode;
        return InkWell(
          onTap: () => onChanged(icon.codePoint),
          borderRadius: BorderRadius.circular(AppConstants.inputRadius),
          child: AnimatedContainer(
            duration: AppConstants.animDuration,
            width: AppConstants.minTapTarget,
            height: AppConstants.minTapTarget,
            decoration: BoxDecoration(
              color: isSelected
                  ? activeColor.withValues(alpha: 0.16)
                  : theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(AppConstants.inputRadius),
              border: Border.all(
                color: isSelected ? activeColor : theme.dividerColor,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Icon(
              icon,
              color: isSelected ? activeColor : theme.textTheme.bodySmall?.color,
            ),
          ),
        );
      }).toList(),
    );
  }
}
