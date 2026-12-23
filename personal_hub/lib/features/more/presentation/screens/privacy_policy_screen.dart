import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/widgets/section_title.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy policy')),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.space16),
        children: const [
          Text('Effective date: December 23, 2026'),
          SizedBox(height: AppConstants.space16),
          SectionTitle(title: '1. Data stored'),
          SizedBox(height: AppConstants.space8),
          Text(
            'Personal Hub stores only the data you enter: profile name, email, habits, habit logs, accounts, categories, transactions, friends, friend ledger entries, notes, reminders, and app preferences.',
          ),
          SizedBox(height: AppConstants.space16),
          SectionTitle(title: '2. Storage and offline access'),
          SizedBox(height: AppConstants.space8),
          Text(
            'Data is stored in Google Firebase (Cloud Firestore, region asia-south1) under your own account ID, with local offline caching enabled on your phone so the app works without internet.',
          ),
          SizedBox(height: AppConstants.space16),
          SectionTitle(title: '3. Guest mode'),
          SizedBox(height: AppConstants.space8),
          Text(
            'Guest mode uses Firebase Anonymous Authentication. Data created as a guest is tied to your current device install and is deleted if you sign out, clear app data, or uninstall the app unless you link a Google account.',
          ),
          SizedBox(height: AppConstants.space16),
          SectionTitle(title: '4. Data sharing and ads'),
          SizedBox(height: AppConstants.space8),
          Text(
            'Personal Hub does not sell your data, does not show ads, and does not include third-party tracking SDKs. Data leaves the app only when you explicitly share or export a file.',
          ),
          SizedBox(height: AppConstants.space16),
          SectionTitle(title: '5. Export and deletion'),
          SizedBox(height: AppConstants.space8),
          Text(
            'You can export your data at any time from More > Import and export as JSON or CSV. You can permanently delete your account and all stored data from Settings > Delete account and data.',
          ),
          SizedBox(height: AppConstants.space16),
          SectionTitle(title: '6. Contact'),
          SizedBox(height: AppConstants.space8),
          Text(
            'For privacy questions or data deletion requests, contact: [CONTACT EMAIL]',
          ),
        ],
      ),
    );
  }
}
