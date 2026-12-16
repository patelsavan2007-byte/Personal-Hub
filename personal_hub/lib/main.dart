import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_hub/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // ProviderScope stores all Riverpod state for the entire app.
  runApp(const ProviderScope(child: PersonalHubApp()));
}
