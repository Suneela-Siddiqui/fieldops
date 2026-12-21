import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_state.dart';
import '../../app/router.dart';
import '../../models/user_role.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'validators.dart';

enum AuthMode { login, register, reset }

/// Sign in, register and reset password (Sprint 1).
///
/// Wide screens get the split layout from the web design: a dark brand
/// panel on the left and the form on the right. Phones get the same form
/// under a compact brand header.
class AuthScreen extends StatefulWidget {
  final AuthMode mode;

  const AuthScreen({super.key, this.mode = AuthMode.login});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  UserRole _role = UserRole.dispatcher;

  AuthMode get _mode => widget.mode;

  void _go(AuthMode mode) => context.go(switch (mode) {
        AuthMode.login => AppRoutes.signIn,
        AuthMode.register => AppRoutes.register,
        AuthMode.reset => AppRoutes.resetPassword,
      });

  void _signIn() => AppScope.read(context).signIn(_role);

  void _sendReset() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('If that email is registered, a reset link is on its way.')),
    );
    _go(AuthMode.login);
  }

  @override
  Widget build(BuildContext context) {
    final form = AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: KeyedSubtree(key: ValueKey(_mode), child: _buildForm()),
    );

    if (Breakpoints.isWide(context)) {
      return Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Expanded(flex: 10, child: _BrandPanel()),
            Expanded(
              flex: 11,
              child: ColoredBox(
                color: AppTheme.surfacePage,
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(56),
                    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: form),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: AppTheme.surfaceInk,
              padding: EdgeInsets.fromLTRB(24, MediaQuery.paddingOf(context).top + 24, 24, 28),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BrandMark(size: 28, textColor: Colors.white),
                  SizedBox(height: 22),
                  Text(
                    'Every repair request, from the first photo to the signed-off job.',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                        height: 1.2,
                        color: Colors.white),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(padding: const EdgeInsets.fromLTRB(24, 28, 24, 32), child: form),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    return switch (_mode) {
      AuthMode.login => _LoginForm(
          role: _role,
          onRole: (r) => setState(() => _role = r),
          onSignIn: _signIn,
          onForgot: () => _go(AuthMode.reset),
          onRegister: () => _go(AuthMode.register),
        ),
      AuthMode.register => _RegisterForm(onCreate: _signIn, onSignIn: () => _go(AuthMode.login)),
      AuthMode.reset => _ResetForm(onSend: _sendReset, onBack: () => _go(AuthMode.login)),
    };
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.surfaceInk,
      padding: const EdgeInsets.fromLTRB(56, 56, 56, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const BrandMark(size: 30, textColor: Colors.white),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Every repair request, from the first photo to the signed-off job.',
                  style: TextStyle(
                      fontSize: 38, fontWeight: FontWeight.w700, letterSpacing: -1.3, height: 1.1, color: Colors.white),
                ),
                SizedBox(height: 22),
                Text(
                  'Customers report a fault. Dispatch assigns the right engineer. Technicians close the job '
                  'on site. One record, one timeline.',
                  style: TextStyle(fontSize: 16, height: 1.6, color: AppTheme.textMuted),
                ),
                SizedBox(height: 30),
                Row(
                  children: [
                    _Stat('4.2h', 'Median response'),
                    SizedBox(width: 28),
                    _Stat('94%', 'First-visit fix'),
                  ],
                ),
              ],
            ),
          ),
          const Text(
            'SPRINT 1 · AUTHENTICATION',
            style:
                TextStyle(fontFamily: AppTheme.fontMono, fontSize: 11, letterSpacing: 1.1, color: AppTheme.textFaint),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;

  const _Stat(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textMuted)),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  final String title;
  final String subtitle;

  const _Heading(this.title, this.subtitle);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.8)),
        const SizedBox(height: 8),
        Text(subtitle, style: const TextStyle(fontSize: 15, height: 1.55, color: AppTheme.textSecondary)),
      ],
    );
  }
}

class _FooterLink extends StatelessWidget {
  final String prompt;
  final String link;
  final VoidCallback onTap;

  const _FooterLink(this.prompt, this.link, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        if (prompt.isNotEmpty) Text('$prompt ', style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
        LinkText(link, onTap: onTap),
      ],
    );
  }
}

/// Runs [onValid] only when every field in the surrounding [Form] passes.
void _submit(BuildContext context, VoidCallback onValid) {
  if (Form.of(context).validate()) onValid();
}

class _LoginForm extends StatelessWidget {
  final UserRole role;
  final ValueChanged<UserRole> onRole;
  final VoidCallback onSignIn;
  final VoidCallback onForgot;
  final VoidCallback onRegister;

  const _LoginForm({
    required this.role,
    required this.onRole,
    required this.onSignIn,
    required this.onForgot,
    required this.onRegister,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      child: AutofillGroup(
        child: Builder(
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Heading('Sign in', 'Use your work email to continue.'),
              const SizedBox(height: 26),
              const LabeledField(
                label: 'Email',
                hint: 'you@company.co',
                keyboardType: TextInputType.emailAddress,
                autofillHints: [AutofillHints.email],
                initialValue: 'dispatch@meridian.co',
                validator: Validators.email,
              ),
              const SizedBox(height: 16),
              LabeledField(
                label: 'Password',
                obscure: true,
                autofillHints: const [AutofillHints.password],
                initialValue: 'demo-password',
                validator: Validators.password,
                trailing: LinkText('Forgot?', onTap: onForgot, fontSize: 13),
              ),
              const SizedBox(height: 26),
              const Text('Sign in as',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textBody)),
              const SizedBox(height: 10),
              ChoiceRow<UserRole>(values: UserRole.values, selected: role, label: (r) => r.label, onSelected: onRole),
              const SizedBox(height: 26),
              ElevatedButton(onPressed: () => _submit(context, onSignIn), child: const Text('Sign in')),
              const SizedBox(height: 26),
              _FooterLink('No account yet?', 'Create one', onRegister),
            ],
          ),
        ),
      ),
    );
  }
}

class _RegisterForm extends StatelessWidget {
  final VoidCallback onCreate;
  final VoidCallback onSignIn;

  const _RegisterForm({required this.onCreate, required this.onSignIn});

  @override
  Widget build(BuildContext context) {
    return Form(
      child: Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Heading('Create your account', 'Takes about a minute. We verify your email before first sign-in.'),
            const SizedBox(height: 26),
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
            const SizedBox(height: 16),
            const LabeledField(
              label: 'Work email',
              keyboardType: TextInputType.emailAddress,
              autofillHints: [AutofillHints.email],
              validator: Validators.email,
            ),
            const SizedBox(height: 16),
            const _NewPasswordField(),
            const SizedBox(height: 26),
            const _TermsCheckbox(),
            const SizedBox(height: 26),
            ElevatedButton(onPressed: () => _submit(context, onCreate), child: const Text('Create account')),
            const SizedBox(height: 26),
            _FooterLink('Already registered?', 'Sign in', onSignIn),
          ],
        ),
      ),
    );
  }
}

/// Password field with the four-segment strength meter from the design.
class _NewPasswordField extends StatefulWidget {
  const _NewPasswordField();

  @override
  State<_NewPasswordField> createState() => _NewPasswordFieldState();
}

class _NewPasswordFieldState extends State<_NewPasswordField> {
  int _strength = 0;

  static const _labels = ['Too short', 'Weak', 'Fair', 'Almost there', 'Strong'];

  @override
  Widget build(BuildContext context) {
    final color = _strength == 4
        ? AppTheme.success
        : _strength >= 2
            ? AppTheme.warning
            : AppTheme.danger;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabeledField(
          label: 'Password',
          obscure: true,
          autofillHints: const [AutofillHints.newPassword],
          validator: Validators.newPassword,
          onChanged: (v) => setState(() => _strength = Validators.passwordStrength(v)),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 5),
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i < _strength ? color : AppTheme.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '${_labels[_strength]}. Use 12 or more characters, mixed case and a number.',
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
      ],
    );
  }
}

/// The terms checkbox must be ticked before an account can be created.
class _TermsCheckbox extends StatelessWidget {
  const _TermsCheckbox();

  @override
  Widget build(BuildContext context) {
    return FormField<bool>(
      initialValue: false,
      validator: (v) => v == true ? null : 'Please accept the terms to continue.',
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => field.didChange(!(field.value ?? false)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Checkbox(
                    value: field.value ?? false,
                    onChanged: field.didChange,
                    activeColor: AppTheme.accent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                  ),
                ),
                const SizedBox(width: 11),
                const Expanded(
                  child: Text(
                    'I agree to the service terms and to FieldOps contacting me about my requests.',
                    style: TextStyle(fontSize: 13, height: 1.5, color: AppTheme.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          if (field.hasError) ...[
            const SizedBox(height: 6),
            Text(field.errorText!, style: const TextStyle(fontSize: 12, color: AppTheme.danger)),
          ],
        ],
      ),
    );
  }
}

class _ResetForm extends StatelessWidget {
  final VoidCallback onSend;
  final VoidCallback onBack;

  const _ResetForm({required this.onSend, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Form(
      child: Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Heading(
              'Reset your password',
              'Enter the email on your account. We will send a single-use link that expires in 30 minutes.',
            ),
            const SizedBox(height: 26),
            const LabeledField(
              label: 'Email',
              keyboardType: TextInputType.emailAddress,
              autofillHints: [AutofillHints.email],
              validator: Validators.email,
            ),
            const SizedBox(height: 26),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              decoration:
                  BoxDecoration(color: AppTheme.accentTint, borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info, size: 20, color: AppTheme.accent),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'If the address is registered you will get an email either way. We never confirm whether an account exists.',
                      style: TextStyle(fontSize: 13, height: 1.55, color: AppTheme.accentHover),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            ElevatedButton(onPressed: () => _submit(context, onSend), child: const Text('Send reset link')),
            const SizedBox(height: 26),
            _FooterLink('', 'Back to sign in', onBack),
          ],
        ),
      ),
    );
  }
}
