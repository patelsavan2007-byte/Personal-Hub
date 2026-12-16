import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';

/// Phase 1 empty shell for the Reminders tab. Full feature arrives in Phase 7.
class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reminders')),
      body: const EmptyState(
        icon: Icons.notifications_none_rounded,
        accentColor: AppColors.remindersTint,
        message: 'No reminders yet. Never miss anything important.',
      ),
    );
  }
}
