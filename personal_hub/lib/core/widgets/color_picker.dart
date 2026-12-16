import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';

/// Row of accessible color circles (48px tap targets) for items and tags.
class ColorPicker extends StatelessWidget {
  const ColorPicker({
    super.key,
    required this.selectedColorValue,
    required this.onChanged,
    this.colors = AppColors.pickerPalette,
  });

  final int selectedColorValue;
  final ValueChanged<int> onChanged;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppConstants.space8,
      runSpacing: AppConstants.space8,
      children: colors.map((color) {
        final colorValue = color.toARGB32();
        final isSelected = colorValue == selectedColorValue;
        return Semantics(
          button: true,
          selected: isSelected,
          label: 'Color option',
          child: InkWell(
            onTap: () => onChanged(colorValue),
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: AppConstants.minTapTarget,
              height: AppConstants.minTapTarget,
              child: Center(
                child: AnimatedContainer(
                  duration: AppConstants.animDuration,
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(
                            color: Theme.of(context).colorScheme.onSurface,
                            width: 2.5,
                          )
                        : null,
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
