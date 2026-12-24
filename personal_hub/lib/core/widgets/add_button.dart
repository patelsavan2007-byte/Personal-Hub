import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';

/// Rectangular extended add button (radius 12, never pill-shaped).
class AddButton extends StatelessWidget {
  const AddButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.add_rounded,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      // Several tab navigators keep their add buttons mounted together.
      heroTag: null,
      onPressed: onPressed,
      elevation: 0,
      highlightElevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.addButtonRadius),
      ),
      icon: Icon(icon),
      label: Text(label),
    );
  }
}
