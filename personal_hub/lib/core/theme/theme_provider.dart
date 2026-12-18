import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

/// Derives the active Flutter [ThemeMode] from the signed-in user's Firestore settings.
/// Falls back to [ThemeMode.system] before login or while loading.
final themeModeProvider = Provider<ThemeMode>((ref) {
  final profile = ref.watch(userProfileProvider).asData?.value;
  if (profile == null) return ThemeMode.system;
  return profile.settings.themeMode.toFlutterThemeMode();
});
