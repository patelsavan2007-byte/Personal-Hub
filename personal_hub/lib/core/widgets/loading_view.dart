import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/theme/app_colors.dart';

/// Calm pulsing skeleton placeholders used while Firestore data loads.
class LoadingView extends StatefulWidget {
  const LoadingView({super.key, this.itemCount = 4});

  final int itemCount;

  @override
  State<LoadingView> createState() => _LoadingViewState();
}

class _LoadingViewState extends State<LoadingView> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? AppColors.darkDivider : AppColors.lightDivider;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final opacity = 0.35 + (_controller.value * 0.35);
        return ListView.separated(
          padding: const EdgeInsets.all(AppConstants.space16),
          itemCount: widget.itemCount,
          separatorBuilder: (_, _) => const SizedBox(height: AppConstants.space12),
          itemBuilder: (_, _) => Container(
            height: 76,
            decoration: BoxDecoration(
              color: baseColor.withValues(alpha: opacity),
              borderRadius: BorderRadius.circular(AppConstants.cardRadius),
            ),
          ),
        );
      },
    );
  }
}
