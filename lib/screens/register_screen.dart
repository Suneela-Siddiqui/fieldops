import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'role_access_screen.dart';

enum _SignupRole { customer, dispatcher, technician }

extension on _SignupRole {
  String get label {
    switch (this) {
      case _SignupRole.customer:
        return 'Customer';
      case _SignupRole.dispatcher:
        return 'Dispatcher';
      case _SignupRole.technician:
        return 'Technician';
    }
  }

  IconData get icon {
    switch (this) {
      case _SignupRole.customer:
        return Icons.person_outline;
      case _SignupRole.dispatcher:
        return Icons.route_outlined;
      case _SignupRole.technician:
        return Icons.build_outlined;
    }
  }
}

/// PRACFIELD-14 — User Registration.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  _SignupRole _role = _SignupRole.customer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfacePage,
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Join FieldOps',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
              const SizedBox(height: 4),
              const Text('Create your account to get started.',
                  style: TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
              const SizedBox(height: 20),
              const Text('Full name', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
              const SizedBox(height: 4),
              const TextField(decoration: InputDecoration(hintText: 'Ayesha Noor')),
              const SizedBox(height: 14),
              const Text('Email', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
              const SizedBox(height: 4),
              const TextField(decoration: InputDecoration(hintText: 'name@company.com')),
              const SizedBox(height: 14),
              const Text('Password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
              const SizedBox(height: 4),
              const TextField(obscureText: true, decoration: InputDecoration(hintText: 'Min. 8 characters')),
              const SizedBox(height: 14),
              const Text('I am a', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
              const SizedBox(height: 8),
              Row(
                children: _SignupRole.values.map((role) {
                  final selected = role == _role;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(() => _role = role),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                          decoration: BoxDecoration(
                            color: selected ? AppTheme.accent : AppTheme.surfaceCard,
                            border: Border.all(color: selected ? AppTheme.accent : AppTheme.border, width: selected ? 2 : 1),
                            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                          ),
                          child: Column(
                            children: [
                              Icon(role.icon, size: 18, color: selected ? AppTheme.accentInk : AppTheme.textSecondary),
                              const SizedBox(height: 4),
                              Text(role.label,
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: selected ? AppTheme.accentInk : AppTheme.textSecondary)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const RoleAccessScreen())),
                child: const Text('Create account'),
              ),
              const SizedBox(height: 24),
              Center(
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                    children: [
                      const TextSpan(text: 'Already have an account? '),
                      TextSpan(
                        text: 'Log in',
                        style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.accent),
                        recognizer: TapGestureRecognizer()..onTap = () => Navigator.of(context).pop(),
                      ),
                    ],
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
