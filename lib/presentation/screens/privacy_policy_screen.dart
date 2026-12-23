import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/brand_mark.dart';
import '../widgets/common.dart';
import '../widgets/liquid_glass.dart';

/// Full, in-app privacy policy. Mirrors the PRIVACY_POLICY.md document at the
/// repository root.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const String effectiveDate = '23 December 2026';

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/settings');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leadingWidth: 58,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: GlassIconButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Back',
              size: 40,
              onTap: () => _back(context),
            ),
          ),
        ),
        title: const Text('Privacy policy'),
      ),
      body: LiquidGlassBackdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const BrandWordmark(badgeSize: 34, fontSize: 21),
                        const SizedBox(height: 14),
                        Text(
                          'Privacy Policy',
                          style: context.texts.displaySmall?.copyWith(
                            fontSize: 28,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Effective date: $effectiveDate',
                          style: context.texts.labelMedium,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'MobiMind AI is an offline-first AI chat app published by M2H Web Solution '
                          '(“we”, “us”). The short version: your conversations are processed and stored '
                          'on your device, and we do not collect, sell or share your personal data. '
                          'An account and cloud sync are optional features you explicitly turn on.',
                          style: context.texts.bodyMedium?.copyWith(
                            color: colors.inkSecondary,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const _PolicyCard(
                    icon: Icons.lock_outline_rounded,
                    title: '1. Information stored on your device',
                    paragraphs: [
                      'Everything you create in MobiMind AI is kept in a private SQLite database '
                          'inside the app’s storage on your device:',
                    ],
                    bullets: [
                      'Conversations, message text, timestamps, the model used and the system prompt.',
                      'App settings: theme, generation parameters, selected model and sync preference.',
                      'Metadata about installed models (name, size, checksum, install time).',
                      'Download records and partly downloaded model files.',
                    ],
                    footer:
                        'This local data stays on your device unless you enable cloud sync. You can '
                        'delete chats at any time from Chat history, and deleting a model removes its file.',
                  ),
                  const SizedBox(height: 12),
                  const _PolicyCard(
                    icon: Icons.block_rounded,
                    title: '2. Information we do NOT collect',
                    bullets: [
                      'No analytics, crash-reporting or advertising SDKs.',
                      'No advertising identifiers, device fingerprints or location data.',
                      'No push notifications or Firebase Cloud Messaging tokens.',
                      'No prompts, replies, chat history or model interactions are sent to any AI '
                          'cloud service — there is no cloud AI fallback. Chats are only uploaded '
                          'if you explicitly turn on optional cloud sync or submit a response report.',
                      'No contact lists, photos, microphone, camera or other sensitive permissions.',
                    ],
                  ),
                  const SizedBox(height: 12),
                  const _PolicyCard(
                    icon: Icons.public_rounded,
                    title: '3. When MobiMind uses the internet',
                    bullets: [
                      'Model downloads: when you choose to download a model, the app connects over '
                          'HTTPS to huggingface.co. Hugging Face, as the file host, receives your IP '
                          'address and standard request headers under its own privacy policy. We do not '
                          'operate or proxy the download server.',
                      'Optional account: if you sign in, the app connects to Google Firebase services '
                          '(Firebase Authentication and Cloud Firestore).',
                      'Optional response reports: if you tap the flag icon on an AI reply and '
                          'submit a report, the reason, your optional note, model ID and (only if '
                          'checked) a short snippet of that reply are sent to our Cloud Firestore '
                          'safety inbox so we can investigate and improve model guidance.',
                      'External links: tapping a license or repository link opens your browser; the '
                          'destination site’s privacy policy applies.',
                    ],
                    footer:
                        'Chatting with an installed model, browsing your history and changing settings '
                        'work entirely without internet access.',
                  ),
                  const SizedBox(height: 12),
                  const _PolicyCard(
                    icon: Icons.cloud_outlined,
                    title: '4. Optional account and cloud sync',
                    paragraphs: [
                      'You can use MobiMind AI without an account. If you choose to sign in — with an '
                          'email address and password or with Google Sign-In — Google Firebase '
                          'Authentication processes your email address, display name (if provided) and '
                          'a user identifier (UID) to create and secure your account.',
                      'If you turn on cloud sync, your conversations and messages are copied to Cloud '
                          'Firestore under users/{your UID}. Security rules restrict this data so only '
                          'your authenticated account can read or write it. Sync uses last-write-wins. '
                          'Data is encrypted in transit (TLS) and at rest by Google Cloud, but it is '
                          'NOT end-to-end encrypted. Installed models and app settings are never uploaded.',
                      'We do not use account data for advertising, profiling or any purpose other than '
                          'providing sign-in and sync. Google processes this data as our service '
                          'provider under the Google Privacy Policy.',
                    ],
                  ),
                  const SizedBox(height: 12),
                  const _PolicyCard(
                    icon: Icons.delete_outline_rounded,
                    title: '5. Deleting your data and account',
                    bullets: [
                      'Local chats: delete one chat, or all chats from Chat history. Uninstalling the '
                          'app removes all local data, including downloaded models.',
                      'Cloud data: turn off cloud sync at any time in Account. Turning it off stops '
                          'uploading and downloading; existing cloud copies stay until you delete them.',
                      'Account deletion: use “Delete account” in the Account screen. The app deletes '
                          'your synced Firestore data, deletes the Firebase Authentication account, then '
                          'clears local chats and sync settings. Installed models remain on the device.',
                      'If deletion asks you to sign in again, sign out and back in, then retry. You can '
                          'also request deletion online through the hosted account-deletion web page '
                          'linked on our Google Play listing, or via developer support.',
                    ],
                  ),
                  const SizedBox(height: 12),
                  const _PolicyCard(
                    icon: Icons.share_outlined,
                    title: '6. Sharing and retention',
                    paragraphs: [
                      'We do not sell your personal data and do not share it with third parties for '
                          'marketing. Data is shared only with the infrastructure providers needed to '
                          'run the optional online features you choose to use: Google Firebase (sign-in '
                          'and sync) and Hugging Face (model file hosting).',
                      'Local data is kept on your device until you delete it or uninstall the app. '
                          'Synced data is kept until you turn off and clear it or delete your account. '
                          'Download records are removed when you clear finished downloads or delete the model.',
                    ],
                  ),
                  const SizedBox(height: 12),
                  const _PolicyCard(
                    icon: Icons.shield_outlined,
                    title: '7. Security',
                    bullets: [
                      'Model downloads are restricted to allowlisted HTTPS URLs on huggingface.co and are '
                          'verified with a SHA-256 checksum before use.',
                      'Firestore access is restricted to the signed-in owner by deployed security rules.',
                      'No method of storage or transmission is completely secure; use a screen lock and '
                          'keep your account password private.',
                    ],
                  ),
                  const SizedBox(height: 12),
                  const _PolicyCard(
                    icon: Icons.child_care_outlined,
                    title: '8. Children',
                    paragraphs: [
                      'MobiMind AI is not directed to children under 13 (or the minimum age required in '
                          'your country). We do not knowingly collect personal information from children. '
                          'If you believe a child has created an account, contact us so we can delete it.',
                    ],
                  ),
                  const SizedBox(height: 12),
                  const _PolicyCard(
                    icon: Icons.tune_rounded,
                    title: '9. Your choices and rights',
                    bullets: [
                      'Use the app fully offline without any account or network connection.',
                      'Sign out or turn off cloud sync at any time without losing local chats.',
                      'Delete individual chats, all local chats, synced data and your account from inside the app.',
                      'Depending on your jurisdiction (for example under GDPR or India’s DPDP Act), you '
                          'may have additional rights to access, correct or erase your data. Contact us '
                          'using the details below.',
                    ],
                  ),
                  const SizedBox(height: 12),
                  const _PolicyCard(
                    icon: Icons.update_rounded,
                    title: '10. Changes to this policy',
                    paragraphs: [
                      'We may update this policy when features change. The updated version will appear '
                          'in the app with a new effective date, and material changes will be reflected '
                          'on the Google Play listing and our hosted policy.',
                    ],
                  ),
                  const SizedBox(height: 12),
                  const _PolicyCard(
                    icon: Icons.mail_outline_rounded,
                    title: '11. Contact',
                    paragraphs: [
                      'MobiMind AI is developed by M2H Web Solution. For privacy questions or data '
                          'deletion requests, reach us through the developer contact details shown on '
                          'the MobiMind AI Google Play listing or our website.',
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.offline_bolt_rounded,
                        size: 14,
                        color: colors.inkTertiary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'This policy is stored inside the app and works offline.',
                          textAlign: TextAlign.center,
                          style: context.texts.labelSmall?.copyWith(
                            color: colors.inkTertiary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _PolicyCard extends StatelessWidget {
  const _PolicyCard({
    required this.icon,
    required this.title,
    this.paragraphs = const [],
    this.bullets = const [],
    this.footer,
  });

  final IconData icon;
  final String title;
  final List<String> paragraphs;
  final List<String> bullets;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bodyStyle = context.texts.bodyMedium?.copyWith(
      color: colors.inkSecondary,
      height: 1.6,
    );
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconTile(icon: icon, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Text(title, style: context.texts.titleLarge),
              ),
            ],
          ),
          if (paragraphs.isNotEmpty || bullets.isNotEmpty)
            const SizedBox(height: 12),
          for (var i = 0; i < paragraphs.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Text(paragraphs[i], style: bodyStyle),
          ],
          if (paragraphs.isNotEmpty && bullets.isNotEmpty)
            const SizedBox(height: 10),
          for (final bullet in bullets)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: colors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(child: Text(bullet, style: bodyStyle)),
                ],
              ),
            ),
          if (footer != null) ...[
            if (bullets.isNotEmpty) const SizedBox(height: 2),
            Text(
              footer!,
              style: bodyStyle?.copyWith(
                color: colors.inkSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
