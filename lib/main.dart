import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'app/app_state.dart';
import 'app/device.dart';
import 'app/platform.dart';
import 'app/router.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(FieldOpsApp(state: AppState(), mobile: runsAsMobileApp, device: PluginDevice()));
}

/// One codebase for web, Android and iOS. The console picks its layout from
/// the available width (see `Breakpoints`). With [mobile], customers and
/// technicians get the phone app instead (see `MobileShell`).
class FieldOpsApp extends StatefulWidget {
  final AppState state;
  final bool mobile;

  /// Camera, dialer and maps. Defaults to [SimulatedDevice] for tests.
  final DeviceActions? device;

  const FieldOpsApp({super.key, required this.state, this.mobile = false, this.device});

  @override
  State<FieldOpsApp> createState() => _FieldOpsAppState();
}

class _FieldOpsAppState extends State<FieldOpsApp> {
  late final GoRouter _router = buildRouter(widget.state, mobile: widget.mobile);
  late final DeviceActions _device = widget.device ?? SimulatedDevice();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: widget.state,
      child: DeviceScope(
        device: _device,
        child: MaterialApp.router(
          title: 'FieldOps',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          routerConfig: _router,
        ),
      ),
    );
  }
}
