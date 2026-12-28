import 'package:flutter/material.dart';
import '../../app/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'auth_screen.dart';

/// Where a password reset link leads (PRACFIELD-71). Saving the new password
/// continues to the app, already signed in.
class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  String _password = '';

  Future<void> _save() async {
    final error = await AppScope.read(context).setNewPassword(_password);
    if (error != null && mounted) showMessage(context, error);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                child: Builder(
                  builder: (context) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(alignment: Alignment.centerLeft, child: BrandMark()),
                      const SizedBox(height: 26),
                      const Text('Choose a new password',
                          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.8)),
                      const SizedBox(height: 8),
                      Text('For ${AppScope.of(context).userName}.',
                          style: const TextStyle(fontSize: 15, color: AppTheme.textSecondary)),
                      const SizedBox(height: 26),
                      NewPasswordField(onChanged: (v) => _password = v),
                      const SizedBox(height: 26),
                      AsyncButton('Save password', onPressed: () async {
                        if (Form.of(context).validate()) await _save();
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
