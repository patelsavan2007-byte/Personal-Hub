import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';

/// Flat static loading placeholder list (no decorative looping animations).
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.itemCount = 4});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final fill = AppColors.raised(context);
    final border = AppColors.divider(context);

    return ListView.separated(
      padding: const EdgeInsets.all(AppConstants.space16),
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: AppConstants.space8),
      itemBuilder: (_, _) => Container(
        height: 60,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(AppConstants.cardRadius),
          border: Border.all(color: border, width: 1),
        ),
      ),
    );
  }
}
