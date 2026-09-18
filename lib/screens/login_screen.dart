import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'register_screen.dart';
import 'reset_password_screen.dart';
import 'role_access_screen.dart';

/// PRACFIELD-13 — User Login.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _logIn() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const RoleAccessScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfacePage,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
              color: AppTheme.accent,
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceCard,
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: const Icon(Icons.location_on, color: AppTheme.accent, size: 18),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'FieldOps',
                    style: TextStyle(color: AppTheme.accentInk, fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: AppTheme.surfaceCard,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                transform: Matrix4.translationValues(0, -16, 0),
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Welcome back',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                      const SizedBox(height: 4),
                      const Text('Log in to manage your jobs.',
                          style: TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
                      const SizedBox(height: 28),
                      const Text('Email', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                      const SizedBox(height: 4),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(hintText: 'name@company.com'),
                      ),
                      const SizedBox(height: 16),
                      const Text('Password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                      const SizedBox(height: 4),
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          hintText: '••••••••',
                          suffixIcon: IconButton(
                            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                color: AppTheme.textMuted, size: 20),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => Navigator.of(context)
                              .push(MaterialPageRoute(builder: (_) => const ResetPasswordScreen())),
                          child: const Text('Forgot password?',
                              style: TextStyle(fontSize: 13, color: AppTheme.accent)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(onPressed: _logIn, child: const Text('Log in')),
                      const SizedBox(height: 24),
                      Row(children: const [
                        Expanded(child: Divider()),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Text('or continue with', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                        ),
                        Expanded(child: Divider()),
                      ]),
                      const SizedBox(height: 24),
                      Row(children: [
                        Expanded(child: OutlinedButton(onPressed: () {}, child: const Text('Google'))),
                        const SizedBox(width: 10),
                        Expanded(child: OutlinedButton(onPressed: () {}, child: const Text('Apple'))),
                      ]),
                      const SizedBox(height: 24),
                      Center(
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                            children: [
                              const TextSpan(text: "Don't have an account? "),
                              TextSpan(
                                text: 'Register',
                                style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.accent),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () => Navigator.of(context)
                                      .push(MaterialPageRoute(builder: (_) => const RegisterScreen())),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
