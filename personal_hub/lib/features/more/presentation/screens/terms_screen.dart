import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/widgets/section_title.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Terms and conditions')),
      body: ListView(
        padding: const EdgeInsets.all(AppConstants.space16),
        children: const [
          Text('Effective date: December 23, 2026'),
          SizedBox(height: AppConstants.space16),
          SectionTitle(title: '1. Personal record keeping'),
          SizedBox(height: AppConstants.space8),
          Text(
            'Personal Hub is a personal productivity and record-keeping tool. It is not a bank, payment service, tax advisor, or accounting system of record.',
          ),
          SizedBox(height: AppConstants.space16),
          SectionTitle(title: '2. Backups and accuracy'),
          SizedBox(height: AppConstants.space8),
          Text(
            'You are responsible for verifying financial records and keeping regular backups using More > Import and export.',
          ),
          SizedBox(height: AppConstants.space16),
          SectionTitle(title: '3. Reminders and alarms'),
          SizedBox(height: AppConstants.space8),
          Text(
            'Android battery optimization, Do Not Disturb, silent mode, or device restarts may affect notification or alarm delivery. Do not rely solely on this app for critical safety or medical alerts.',
          ),
          SizedBox(height: AppConstants.space16),
          SectionTitle(title: '4. Guest accounts'),
          SizedBox(height: AppConstants.space8),
          Text(
            'Guest data is not permanent. Signing out of a guest session deletes that guest data.',
          ),
          SizedBox(height: AppConstants.space16),
          SectionTitle(title: '5. Warranty and liability'),
          SizedBox(height: AppConstants.space8),
          Text(
            'This software is provided as-is without warranties of uninterrupted availability. Governing law: [GOVERNING LAW].',
          ),
          SizedBox(height: AppConstants.space16),
          SectionTitle(title: '6. Contact'),
          SizedBox(height: AppConstants.space8),
          Text(
            'Questions about these terms can be sent to: [CONTACT EMAIL]',
          ),
        ],
      ),
    );
  }
}
