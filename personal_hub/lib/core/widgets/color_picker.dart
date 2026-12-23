import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';

/// Fixed 12-color non-purple palette selector with 48 dp tap targets.
class ColorPicker extends StatelessWidget {
  const ColorPicker({
    super.key,
    required this.selectedColorValue,
    required this.onChanged,
    this.colors = AppColors.itemPalette,
  });

  final int selectedColorValue;
  final ValueChanged<int> onChanged;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: colors.map((color) {
        final colorValue = color.toARGB32();
        final isSelected = colorValue == selectedColorValue;
        return Semantics(
          button: true,
          selected: isSelected,
          label: 'Color option',
          child: InkWell(
            onTap: () => onChanged(colorValue),
            borderRadius: BorderRadius.circular(AppConstants.cardRadius),
            child: SizedBox(
              width: AppConstants.minTapTarget,
              height: AppConstants.minTapTarget,
              child: Center(
                child: AnimatedContainer(
                  duration: AppConstants.animDuration,
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(AppConstants.cardRadius),
                    border: isSelected
                        ? Border.all(
                            color: Theme.of(context).colorScheme.onSurface,
                            width: 2.5,
                          )
                        : Border.all(
                            color: AppColors.divider(context),
                            width: 1,
                          ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                      : null,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
