import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/widgets/app_card.dart';
import 'package:personal_hub/core/widgets/app_logo_mark.dart';
import 'package:personal_hub/core/widgets/section_title.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.space16),
        children: [
          AppCard(
            child: Row(
              children: [
                const AppLogoMark(size: 52),
                const SizedBox(width: AppConstants.space16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppConstants.appName,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text(
                      'Version ${AppConstants.appVersion}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      'Schema v${AppConstants.currentSchemaVersion}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'Habit score formula'),
          const SizedBox(height: AppConstants.space8),
          const AppCard(
            child: Text(
              'Score uses the last 30 scheduled days up to the target date (skipping days marked skipped). '
              'Each day receives a linear recency weight from 1 (oldest) to N (newest). '
              'Score = round(100 * completed weight / total weight). '
              'Month change compares today against 30 days ago; year change compares against 365 days ago.',
            ),
          ),
          const SizedBox(height: AppConstants.space24),
          const SectionTitle(title: 'Open source and audio licenses'),
          const SizedBox(height: AppConstants.space8),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Uses Flutter, Riverpod, GoRouter, Firebase, fl_chart, archive, csv, file_picker, share_plus, alarm, flutter_local_notifications, and Inter font (SIL Open Font License).',
                ),
                const SizedBox(height: AppConstants.space8),
                const Text(
                  'Bundled fallback alarm sound (assets/audio/alarm.wav) is a synthesized sine chime created for this app.',
                ),
                const SizedBox(height: AppConstants.space12),
                OutlinedButton(
                  onPressed: () => showLicensePage(
                    context: context,
                    applicationName: AppConstants.appName,
                    applicationVersion: AppConstants.appVersion,
                  ),
                  child: const Text('View open source licenses'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
