import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/widgets/empty_state.dart';

/// Phase 1 empty shell for the Notes tab. Full feature arrives in Phase 6.
class NotesScreen extends StatelessWidget {
  const NotesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notes')),
      body: const EmptyState(
        icon: Icons.sticky_note_2_outlined,
        accentColor: AppColors.notesTint,
        message: 'Your notes will live here.',
      ),
    );
  }
}
