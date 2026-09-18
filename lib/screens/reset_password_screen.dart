import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// PRACFIELD-15 — Reset Password (two-step flow).
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  int _step = 1;

  Widget _iconBadge(IconData icon, Color color, {Color ink = Colors.white}) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
      child: Icon(icon, color: ink, size: 24),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfacePage,
      appBar: AppBar(
        title: const Text('Reset password'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(child: Text('Step $_step of 2', style: const TextStyle(fontSize: 12, color: AppTheme.accentInk))),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: _step == 1 ? _buildStepOne() : _buildStepTwo(),
        ),
      ),
    );
  }

  Widget _buildStepOne() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _iconBadge(Icons.lock_outline, AppTheme.accent),
        const SizedBox(height: 20),
        const Text('Forgot password?',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
        const SizedBox(height: 6),
        const Text("Enter the email linked to your account and we'll send a reset code.",
            style: TextStyle(fontSize: 14, color: AppTheme.textSecondary, height: 1.5)),
        const SizedBox(height: 24),
        const Text('Email', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
        const SizedBox(height: 4),
        const TextField(decoration: InputDecoration(hintText: 'name@company.com')),
        const SizedBox(height: 24),
        ElevatedButton(onPressed: () => setState(() => _step = 2), child: const Text('Send reset code')),
      ],
    );
  }

  Widget _buildStepTwo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _iconBadge(Icons.verified_outlined, AppTheme.success),
        const SizedBox(height: 20),
        const Text('Set new password',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
        const SizedBox(height: 6),
        const Text('Code verified. Choose a new password for your account.',
            style: TextStyle(fontSize: 14, color: AppTheme.textSecondary, height: 1.5)),
        const SizedBox(height: 24),
        const Text('New password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
        const SizedBox(height: 4),
        const TextField(obscureText: true, decoration: InputDecoration(hintText: 'Min. 8 characters')),
        const SizedBox(height: 14),
        const Text('Confirm password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
        const SizedBox(height: 4),
        const TextField(obscureText: true, decoration: InputDecoration(hintText: 'Re-enter password')),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
          child: const Text('Update password'),
        ),
      ],
    );
  }
}
