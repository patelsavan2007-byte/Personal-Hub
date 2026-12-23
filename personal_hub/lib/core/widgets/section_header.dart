export 'section_title.dart';

import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/widgets/section_title.dart';

/// Backwards-compatible alias for [SectionTitle].
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return SectionTitle(
      title: title,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}
