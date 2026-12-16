import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';

/// Phase 1 empty shell for the Habits tab. Full feature arrives in Phase 3.
class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Habits')),
      body: const EmptyState(
        icon: Icons.check_circle_outline_rounded,
        accentColor: AppColors.habitsTint,
        message: 'No habits yet. Start with one small habit.',
      ),
    );
  }
}
