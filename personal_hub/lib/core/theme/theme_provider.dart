import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

/// Derives active ThemeMode from Firestore settings. Defaults to dark theme.
final themeModeProvider = Provider<ThemeMode>((ref) {
  final profile = ref.watch(userProfileProvider).asData?.value;
  if (profile == null) return ThemeMode.dark;
  return profile.settings.themeMode.toFlutterThemeMode();
});
