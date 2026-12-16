import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';

/// Small status chip displayed when the phone has no internet connection.
class OfflineChip extends StatelessWidget {
  const OfflineChip({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.space12,
        vertical: AppConstants.space4,
      ),
      decoration: BoxDecoration(
        color: AppColors.warningAmber.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.warningAmber.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 14,
            color: AppColors.warningAmber,
          ),
          const SizedBox(width: AppConstants.space4),
          Text(
            'Offline - will sync',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.warningAmber,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
