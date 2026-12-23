import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';

/// Rectangular segmented tab selector (radius 8, no pill shapes).
class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<({T value, String label})> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final divider = AppColors.divider(context);
    final accent = AppColors.accent(context);
    final surface = Theme.of(context).colorScheme.surface;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppConstants.cardRadius),
        border: Border.all(color: divider, width: 1),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) Container(width: 1, height: 34, color: divider),
            Expanded(
              child: InkWell(
                onTap: () => onChanged(options[i].value),
                borderRadius: BorderRadius.circular(AppConstants.cardRadius - 1),
                child: Container(
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: options[i].value == selected
                        ? accent.withValues(alpha: 0.16)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppConstants.cardRadius - 1),
                  ),
                  child: Text(
                    options[i].label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: options[i].value == selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: options[i].value == selected
                              ? accent
                              : AppColors.secondaryText(context),
                        ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
