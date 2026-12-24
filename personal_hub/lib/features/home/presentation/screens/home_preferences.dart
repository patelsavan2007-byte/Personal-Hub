import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

Future<void> customizeHome(BuildContext context, WidgetRef ref) async {
  final settings = ref.read(userSettingsProvider);
  final order = settings.homeOrder.toList();
  var hidden = settings.hideHomeDetails;
  final save = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (context) => StatefulBuilder(
      builder: (context, update) {
        void move(int index, int offset) {
          update(() => order.insert(index + offset, order.removeAt(index)));
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Customize Home',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < order.length; i++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(order[i].label),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Move ${order[i].label} up',
                        onPressed: i == 0 ? null : () => move(i, -1),
                        icon: const Icon(Icons.arrow_upward_rounded),
                      ),
                      IconButton(
                        tooltip: 'Move ${order[i].label} down',
                        onPressed: i == order.length - 1
                            ? null
                            : () => move(i, 1),
                        icon: const Icon(Icons.arrow_downward_rounded),
                      ),
                    ],
                  ),
                ),
              const Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Hide previews'),
                subtitle: const Text(
                  'Only show section names and add buttons on Home.',
                ),
                value: hidden,
                onChanged: (value) => update(() => hidden = value),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Save layout'),
              ),
            ],
          ),
        );
      },
    ),
  );
  if (save != true || !context.mounted) return;
  final next = ref
      .read(userSettingsProvider)
      .copyWith(homeOrder: List.unmodifiable(order), hideHomeDetails: hidden);
  await ref.read(settingsControllerProvider.notifier).updateSettings(next);
  if (context.mounted && ref.read(settingsControllerProvider).hasError) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not save Home layout. Please try again.'),
      ),
    );
  }
}
