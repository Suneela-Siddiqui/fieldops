import 'package:flutter/material.dart';
import '../app/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Shows [child] once the first load has finished, a spinner until then, and
/// a Retry button when the backend can't be reached (PRACFIELD-72).
class LoadingGate extends StatelessWidget {
  final Widget child;

  const LoadingGate({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final error = app.loadError;
    if (error == null && !app.loading) return child;
    return Scaffold(
      body: Center(
        child: error == null
            ? const CircularProgressIndicator(semanticsLabel: 'Loading')
            : ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 36, color: AppTheme.textMuted),
                    const SizedBox(height: 14),
                    Text(error, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, height: 1.5)),
                    const SizedBox(height: 20),
                    AsyncButton('Retry', onPressed: app.reload),
                    const SizedBox(height: 8),
                    TextButton(onPressed: app.signOut, child: const Text('Sign out')),
                  ],
                ),
              ),
      ),
    );
  }
}
