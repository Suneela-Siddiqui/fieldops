import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_state.dart';
import '../../app/router.dart';
import '../../models/user_role.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../auth/auth_screen.dart' show AuthMode;
import '../auth/validators.dart';

/// Customer sign in, create account and reset password on the phone
/// (PRACFIELD-39), from the "FieldOps Customer App" design.
class MobileAuthScreen extends StatelessWidget {
  final AuthMode mode;

  const MobileAuthScreen({super.key, this.mode = AuthMode.login});

  @override
  Widget build(BuildContext context) => switch (mode) {
        AuthMode.login => const _SignIn(),
        AuthMode.register => const _Register(),
        AuthMode.reset => const _Reset(),
      };
}

/// Scrolling page with the phone's 24px margins and an optional back arrow
/// and title, shared by every mobile auth screen.
class MobileFormPage extends StatelessWidget {
  final String? title;
  final List<Widget> children;
  final Widget? footer;

  const MobileFormPage({super.key, this.title, required this.children, this.footer});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceCard,
      appBar: title == null
          ? null
          : AppBar(
              title: Text(title!),
              shape: const Border(),
              leading: BackButton(onPressed: () => context.go(AppRoutes.signIn)),
            ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(24, title == null ? 34 : 12, 24, 0),
              sliver: SliverList.list(children: children),
            ),
            if (footer != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(padding: const EdgeInsets.fromLTRB(24, 24, 24, 20), child: footer),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The 44px teal tile at the top of the sign-in screens.
class MobileBrandTile extends StatelessWidget {
  const MobileBrandTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(color: AppTheme.accent, borderRadius: BorderRadius.circular(13)),
      ),
    );
  }
}

class MobileHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const MobileHeading(this.title, this.subtitle, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -1, height: 1.15)),
        const SizedBox(height: 6),
        Text(subtitle, style: const TextStyle(fontSize: 15, height: 1.5, color: AppTheme.textSecondary)),
      ],
    );
  }
}

/// Password field with a Show / Hide toggle.
class PasswordField extends StatefulWidget {
  final String label;
  final String? initialValue;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final List<String> autofillHints;

  const PasswordField({
    super.key,
    this.label = 'Password',
    this.initialValue,
    this.validator = Validators.password,
    this.onChanged,
    this.autofillHints = const [AutofillHints.password],
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: widget.label,
      obscure: _hidden,
      initialValue: widget.initialValue,
      autofillHints: widget.autofillHints,
      validator: widget.validator,
      onChanged: widget.onChanged,
      suffix: TextButton(
        onPressed: () => setState(() => _hidden = !_hidden),
        child: Text(_hidden ? 'Show' : 'Hide', style: const TextStyle(fontSize: 13)),
      ),
    );
  }
}

/// Outlined secondary button from the phone designs.
class SecondaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onPressed;

  const SecondaryButton(this.label, {super.key, this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: icon == null ? null : Icon(icon, size: 20),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
        textStyle: const TextStyle(fontFamily: AppTheme.fontSans, fontSize: 15, fontWeight: FontWeight.w600),
      ),
    );
  }
}

void _submit(BuildContext context, VoidCallback onValid) {
  FocusScope.of(context).unfocus();
  if (Form.of(context).validate()) onValid();
}

class _SignIn extends StatelessWidget {
  const _SignIn();

  @override
  Widget build(BuildContext context) {
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    return Form(
      child: AutofillGroup(
        child: Builder(
          builder: (context) => MobileFormPage(
            footer: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Prompt('New here?', 'Create an account', () => context.go(AppRoutes.register)),
                const SizedBox(height: 12),
                _Prompt('Field engineer?', 'Sign in with your ID', () => context.go(AppRoutes.engineerSignIn)),
              ],
            ),
            children: [
              const MobileBrandTile(),
              const SizedBox(height: 16),
              const MobileHeading('Welcome back', 'Sign in to report a fault or check on a repair.'),
              const SizedBox(height: 26),
              const LabeledField(
                label: 'Email',
                keyboardType: TextInputType.emailAddress,
                autofillHints: [AutofillHints.email],
                initialValue: 'p.raman@meridian.co',
                validator: Validators.email,
              ),
              const SizedBox(height: 14),
              const PasswordField(initialValue: 'demo-password'),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.go(AppRoutes.resetPassword),
                  child: const Text('Forgot password?'),
                ),
              ),
              const SizedBox(height: 4),
              ElevatedButton(
                onPressed: () => _submit(context, () => AppScope.read(context).signIn(UserRole.customer)),
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: const Text('Sign in'),
              ),
              const SizedBox(height: 12),
              SecondaryButton(
                ios ? 'Use Face ID' : 'Use fingerprint',
                icon: ios ? Icons.face_outlined : Icons.fingerprint,
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content:
                        Text('Sign in with your password once to turn on ${ios ? 'Face ID' : 'fingerprint sign in'}.'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Prompt extends StatelessWidget {
  final String prompt;
  final String link;
  final VoidCallback onTap;

  const _Prompt(this.prompt, this.link, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('$prompt ', style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
        LinkText(link, onTap: onTap),
      ],
    );
  }
}

/// Companies a customer can register under. Until there is a backend this
/// is the demo customer list.
const registerCompanies = ['Meridian Ltd', 'Kestrel Property', 'Aldwych Retail'];

class _Register extends StatefulWidget {
  const _Register();

  @override
  State<_Register> createState() => _RegisterState();
}

class _RegisterState extends State<_Register> {
  int _strength = 0;
  bool _agreed = false;
  bool _showTermsError = false;

  @override
  Widget build(BuildContext context) {
    final strong = _strength == 4;
    return Form(
      child: Builder(
        builder: (context) => MobileFormPage(
          title: 'Create account',
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: LabeledField(
                    label: 'First name',
                    autofillHints: const [AutofillHints.givenName],
                    validator: (v) => Validators.required(v, 'first name'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LabeledField(
                    label: 'Last name',
                    autofillHints: const [AutofillHints.familyName],
                    validator: (v) => Validators.required(v, 'last name'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const LabeledField(
              label: 'Work email',
              keyboardType: TextInputType.emailAddress,
              autofillHints: [AutofillHints.email],
              validator: Validators.email,
            ),
            const SizedBox(height: 14),
            const Text('Company',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textBody)),
            const SizedBox(height: 7),
            DropdownButtonFormField<String>(
              hint: const Text('Choose your company'),
              items: [for (final c in registerCompanies) DropdownMenuItem(value: c, child: Text(c))],
              onChanged: (_) {},
              validator: (v) => v == null ? 'Choose your company.' : null,
              borderRadius: BorderRadius.circular(12),
            ),
            const SizedBox(height: 14),
            PasswordField(
              validator: Validators.newPassword,
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (v) => setState(() => _strength = Validators.passwordStrength(v)),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(strong ? Icons.check_circle : Icons.info_outline,
                    size: 16, color: strong ? AppTheme.success : AppTheme.textMuted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${strong ? 'Strong.' : 'Not strong yet.'} Needs 12+ characters, mixed case and a number.',
                    style: TextStyle(fontSize: 12, color: strong ? AppTheme.success : AppTheme.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            InkWell(
              onTap: () => setState(() => _agreed = !_agreed),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Checkbox(
                      value: _agreed,
                      onChanged: (v) => setState(() => _agreed = v ?? false),
                      activeColor: AppTheme.accent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                    ),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Text('I agree to the service terms and privacy notice.',
                        style: TextStyle(fontSize: 14, height: 1.45, color: AppTheme.textBody)),
                  ),
                ],
              ),
            ),
            if (_showTermsError && !_agreed) ...[
              const SizedBox(height: 6),
              const Text('Please accept the terms to continue.',
                  style: TextStyle(fontSize: 12, color: AppTheme.danger)),
            ],
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: () {
                setState(() => _showTermsError = true);
                _submit(context, () {
                  if (_agreed) AppScope.read(context).signIn(UserRole.customer);
                });
              },
              child: const Text('Create account'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _Reset extends StatefulWidget {
  const _Reset();

  @override
  State<_Reset> createState() => _ResetState();
}

class _ResetState extends State<_Reset> {
  static const resendAfter = 60;

  final _email = TextEditingController(text: 'p.raman@meridian.co');
  String? _sentTo;
  int _wait = 0;
  Timer? _timer;

  void _send() {
    setState(() {
      _sentTo = _email.text.trim();
      _wait = resendAfter;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _wait--);
      if (_wait <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sentTo = _sentTo;
    if (sentTo == null) {
      return Form(
        child: Builder(
          builder: (context) => MobileFormPage(
            title: 'Reset password',
            children: [
              const Text('Enter the email on your account and we will send a single-use reset link.',
                  style: TextStyle(fontSize: 15, height: 1.5, color: AppTheme.textSecondary)),
              const SizedBox(height: 22),
              const Text('Email',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textBody)),
              const SizedBox(height: 7),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                validator: Validators.email,
                style: const TextStyle(fontSize: 15),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                onPressed: () => _submit(context, _send),
                child: const Text('Send reset link'),
              ),
            ],
          ),
        ),
      );
    }

    return MobileFormPage(
      title: 'Reset password',
      footer: SecondaryButton('Back to sign in', onPressed: () => context.go(AppRoutes.signIn)),
      children: [
        const SizedBox(height: 12),
        Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: AppTheme.accentTint, borderRadius: BorderRadius.circular(20)),
            child: const Icon(Icons.mail_outline, size: 30, color: AppTheme.accent),
          ),
        ),
        const SizedBox(height: 18),
        const Text('Check your email',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.8)),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(children: [
            const TextSpan(text: 'We sent a single-use reset link to '),
            TextSpan(text: sentTo, style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
            const TextSpan(text: '. It expires in 30 minutes.'),
          ]),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, height: 1.5, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 24),
        SurfaceCard(
          padding: const EdgeInsets.all(16),
          radius: AppTheme.radiusLg,
          color: AppTheme.surfacePage,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Did not arrive?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              const Text('Check the spam folder, then resend. You can request a new link every 60 seconds.',
                  style: TextStyle(fontSize: 14, height: 1.5, color: AppTheme.textSecondary)),
              const SizedBox(height: 10),
              TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 36)),
                onPressed: _wait > 0 ? null : _send,
                child: Text(_wait > 0 ? 'Resend link · ${_wait}s' : 'Resend link'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration:
              BoxDecoration(color: AppTheme.warningTint, borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, size: 20, color: AppTheme.warning),
              SizedBox(width: 10),
              Expanded(
                child: Text('Signing in on a shared device? Sign out of all sessions after resetting.',
                    style: TextStyle(fontSize: 13, height: 1.5, color: AppTheme.warning)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Technician sign in with an engineer ID (PRACFIELD-40), from the
/// "FieldOps Technician App" design.
class EngineerSignInScreen extends StatelessWidget {
  const EngineerSignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Form(
      child: AutofillGroup(
        child: Builder(
          builder: (context) => MobileFormPage(
            footer: _Prompt('Not an engineer?', 'Customer sign in', () => context.go(AppRoutes.signIn)),
            children: [
              const MobileBrandTile(),
              const SizedBox(height: 16),
              const MobileHeading('FieldOps Engineer', "Sign in with your engineer ID to load today's jobs."),
              const SizedBox(height: 26),
              const LabeledField(
                label: 'Engineer ID',
                hint: 'ENG-0000',
                initialValue: 'ENG-2214',
                autofillHints: [AutofillHints.username],
                validator: Validators.engineerId,
              ),
              const SizedBox(height: 14),
              const PasswordField(initialValue: 'demo-password'),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.accentTint,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your role',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.accentHover)),
                    SizedBox(height: 4),
                    Text(
                      'Engineer accounts see assigned jobs, parts and site notes. Queue assignment and customer '
                      'records stay with dispatch.',
                      style: TextStyle(fontSize: 13, height: 1.5, color: AppTheme.accentHover),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: () => _submit(context, () => AppScope.read(context).signIn(UserRole.technician)),
                style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                child: const Text('Sign in'),
              ),
              const SizedBox(height: 6),
              Center(
                child: TextButton(
                  onPressed: () => context.go(AppRoutes.resetPassword),
                  child: const Text('Forgot password?'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
