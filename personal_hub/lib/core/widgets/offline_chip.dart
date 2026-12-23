import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';

/// Rectangular status chip displayed when Firestore is offline or has pending writes.
class OfflineChip extends StatelessWidget {
  const OfflineChip({super.key});

  @override
  Widget build(BuildContext context) {
    final warn = AppColors.warning(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.space8,
        vertical: AppConstants.space4,
      ),
      decoration: BoxDecoration(
        color: warn.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppConstants.tableRadius),
        border: Border.all(color: warn.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off_rounded, size: 13, color: warn),
          const SizedBox(width: AppConstants.space4),
          Text(
            'Offline, will sync',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: warn,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
