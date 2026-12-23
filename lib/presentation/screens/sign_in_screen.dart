import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../application/sync_controller.dart';
import '../../data/auth/auth_service.dart';
import '../../domain/models/app_user.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_mark.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../widgets/liquid_glass.dart';

/// Optional account screen. Every account feature degrades gracefully when
/// Firebase is unavailable; the user can always continue offline.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _creating = false;
  bool _busy = false;
  bool _obscure = true;
  bool _backupChats = true;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/chat');
    }
  }

  Future<void> _afterSignedIn(AppUser user) async {
    if (_backupChats) {
      await ref.read(settingsProvider.notifier).enableSync(user.uid);
      unawaited(ref.read(syncProvider.notifier).syncNow());
    }
    if (!mounted) return;
    showAppSnack(
      context,
      _backupChats
          ? 'Signed in as ${user.bestName}. Chat backup is on.'
          : 'Signed in as ${user.bestName}.',
    );
    _leave();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Something went wrong. Check your connection and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    final auth = ref.read(environmentProvider).authService;
    await _run(() async {
      final user = await auth.signInWithGoogle();
      await _afterSignedIn(user);
    });
  }

  Future<void> _submitEmail() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = ref.read(environmentProvider).authService;
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    await _run(() async {
      final user = _creating
          ? await auth.createAccountWithEmail(
              email: email,
              password: password,
              displayName: _nameController.text,
            )
          : await auth.signInWithEmail(email, password);
      await _afterSignedIn(user);
    });
  }

  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    if (!_emailPattern.hasMatch(email)) {
      setState(() {
        _error = 'Enter your email address above, then tap “Forgot password” again.';
      });
      return;
    }
    final auth = ref.read(environmentProvider).authService;
    await _run(() async {
      await auth.sendPasswordReset(email);
    });
    if (!mounted || _error != null) return;
    showAppSnack(context, 'Password reset email sent to $email.');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final texts = context.texts;
    final env = ref.watch(environmentProvider);
    final accountsAvailable = env.accountsAvailable;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: context.canPop()
            ? Padding(
                padding: const EdgeInsets.only(left: 10),
                child: Center(
                  child: GlassIconButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back',
                    onTap: () => context.pop(),
                  ),
                ),
              )
            : null,
      ),
      body: LiquidGlassBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: colors.accent.withValues(
                                alpha: context.isDark ? 0.30 : 0.20,
                              ),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const BrandBadge(size: 68, radius: 20),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      accountsAvailable
                          ? 'Keep your chats in sync.'
                          : 'Chat offline, your way.',
                      textAlign: TextAlign.center,
                      style: texts.displaySmall?.copyWith(fontSize: 30),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'An account is optional. It lets you back up conversations '
                      'across devices. Your models and prompts always run on this device.',
                      textAlign: TextAlign.center,
                      style: texts.bodyMedium?.copyWith(
                        color: colors.inkSecondary,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (!accountsAvailable) ...[
                      InfoBanner(
                        tone: BannerTone.warning,
                        message:
                            env.firebaseWarning ??
                            'Account services are not available in this build. '
                                'Offline chat works normally.',
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: _leave,
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                        ),
                        child: const Text('Continue offline'),
                      ),
                    ] else ...[
                      _buildFormCard(context),
                      const SizedBox(height: 14),
                      TextButton(
                        onPressed: _busy ? null : _leave,
                        style: TextButton.styleFrom(
                          foregroundColor: colors.inkSecondary,
                        ),
                        child: const Text('Continue without an account'),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: colors.inkTertiary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'No ads · No trackers · Delete your account anytime',
                            textAlign: TextAlign.center,
                            style: texts.labelSmall?.copyWith(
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

  Widget _buildFormCard(BuildContext context) {
    final colors = context.colors;
    return GlassSurface(
      radius: AppRadius.xl,
      blur: 24,
      padding: const EdgeInsets.all(20),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassSegmentedControl<bool>(
                values: const [false, true],
                selected: _creating,
                labelBuilder: (v) => v ? 'Create account' : 'Sign in',
                onChanged: _busy
                    ? null
                    : (value) {
                        setState(() {
                          _creating = value;
                          _error = null;
                        });
                        _formKey.currentState?.reset();
                      },
              ),
              const SizedBox(height: 18),
              if (_error != null) ...[
                InfoBanner(
                  tone: BannerTone.danger,
                  message: _error!,
                  onDismiss: () => setState(() => _error = null),
                ),
                const SizedBox(height: 14),
              ],
              OutlinedButton(
                onPressed: _busy ? null : _google,
                style: OutlinedButton.styleFrom(
                  backgroundColor: colors.surfaceRaised,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const _GoogleGlyph(),
                    const SizedBox(width: 10),
                    const Text('Continue with Google'),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: Divider(color: colors.border)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'or use email',
                      style: context.texts.labelSmall?.copyWith(
                        color: colors.inkTertiary,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: colors.border)),
                ],
              ),
              const SizedBox(height: 16),
              if (_creating) ...[
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  decoration: const InputDecoration(
                    labelText: 'Display name (optional)',
                    prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (!_emailPattern.hasMatch(text)) {
                    return 'Enter a valid email address.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                autofillHints: [
                  _creating ? AutofillHints.newPassword : AutofillHints.password,
                ],
                onFieldSubmitted: (_) => _submitEmail(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                  suffixIcon: IconButton(
                    tooltip: _obscure ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (value) {
                  final text = value ?? '';
                  if (text.length < 6) {
                    return 'Use at least 6 characters.';
                  }
                  return null;
                },
              ),
              if (!_creating)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _busy ? null : _forgotPassword,
                    style: TextButton.styleFrom(
                      foregroundColor: colors.inkSecondary,
                      textStyle: TextStyle(
                        fontFamily: AppTheme.fontSans,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    child: const Text('Forgot password?'),
                  ),
                )
              else
                const SizedBox(height: 16),
              const SizedBox(height: 10),
              InkWell(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                onTap: _busy
                    ? null
                    : () => setState(() => _backupChats = !_backupChats),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: _backupChats,
                          onChanged: _busy
                              ? null
                              : (v) => setState(() => _backupChats = v ?? true),
                          activeColor: colors.accent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Automatically back up my chat history to this account',
                          style: context.texts.bodySmall?.copyWith(
                            color: colors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _busy ? null : _submitEmail,
                child: _busy
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: colors.onAccent,
                        ),
                      )
                    : Text(_creating ? 'Create account' : 'Sign in'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoogleGlyph extends StatelessWidget {
  const _GoogleGlyph();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.square(
      dimension: 20,
      child: CustomPaint(painter: _GoogleGPainter()),
    );
  }
}

/// Crisp four-color vector Google "G" mark.
class _GoogleGPainter extends CustomPainter {
  const _GoogleGPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);
    final radius = w * 0.42;
    final stroke = w * 0.18;
    final rect = Rect.fromCircle(center: center, radius: radius);

    Paint arc(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt
      ..isAntiAlias = true;

    // Blue right arc + horizontal bar.
    canvas.drawArc(rect, -0.35, 1.15, false, arc(const Color(0xFF4285F4)));
    canvas.drawLine(
      Offset(w * 0.50, h * 0.50),
      Offset(w * 0.94, h * 0.50),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt
        ..isAntiAlias = true,
    );
    // Green bottom arc.
    canvas.drawArc(rect, 0.78, 1.56, false, arc(const Color(0xFF34A853)));
    // Yellow left arc.
    canvas.drawArc(rect, 2.34, 1.56, false, arc(const Color(0xFFFBBC05)));
    // Red top arc.
    canvas.drawArc(rect, 3.90, 1.65, false, arc(const Color(0xFFEA4335)));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
