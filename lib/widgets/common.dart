import 'dart:async';

import 'package:flutter/material.dart';
import '../models/service_request.dart';
import '../theme/app_theme.dart';

/// Layout breakpoints shared by every screen. Below [wide] the app uses its
/// phone layout (Android, iOS, narrow browser windows); at or above it, the
/// desktop web layout with a sidebar.
class Breakpoints {
  Breakpoints._();

  static const wide = 960.0;

  /// Content width at which the request list switches from cards to a table.
  static const table = 720.0;

  static bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= wide;
}

/// The FieldOps logo: the Fast F mark followed by the name.
class BrandMark extends StatelessWidget {
  final double size;
  final Color textColor;

  const BrandMark({super.key, this.size = 28, this.textColor = AppTheme.textPrimary});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        LogoMark(size: size),
        const SizedBox(width: 12),
        Text(
          'FieldOps',
          style: TextStyle(
              fontSize: 16 + (size - 28) / 2, fontWeight: FontWeight.w700, letterSpacing: -0.3, color: textColor),
        ),
      ],
    );
  }
}

/// The Fast F mark on its own, for places too small for the name.
class LogoMark extends StatelessWidget {
  final double size;

  const LogoMark({super.key, this.size = 28});

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: const _LogoMarkPainter());
}

/// Draws the Fast F on its teal tile. The points are on the 64-unit grid of
/// docs/brand/logo-mark.svg, so change both together.
class _LogoMarkPainter extends CustomPainter {
  const _LogoMarkPainter();

  static const _topBar = [Offset(24, 14), Offset(52, 14), Offset(46.5, 25), Offset(18.5, 25)];
  static const _lowerBar = [
    Offset(16.5, 30),
    Offset(40, 30),
    Offset(34.5, 41),
    Offset(23.5, 41),
    Offset(18.5, 51),
    Offset(12, 51),
    Offset(12, 39),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 64, 64), const Radius.circular(20)),
      Paint()..color = AppTheme.accent,
    );
    _drawBar(canvas, _topBar, Colors.white);
    _drawBar(canvas, _lowerBar, const Color(0xFF7CD4DE));
  }

  void _drawBar(Canvas canvas, List<Offset> points, Color color) {
    final path = Path()..addPolygon(points, true);
    canvas.drawPath(path, Paint()..color = color);
    // The outline rounds the corners.
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_LogoMarkPainter oldDelegate) => false;
}

class Pill extends StatelessWidget {
  final String label;
  final Color foreground;
  final Color background;

  const Pill({super.key, required this.label, required this.foreground, required this.background});

  factory Pill.status(RequestStatus status) =>
      Pill(label: status.label, foreground: status.foreground, background: status.background);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppTheme.radiusPill)),
      child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: foreground)),
    );
  }
}

/// White rounded card with the hairline border used across the console.
class SurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final double radius;

  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color = AppTheme.surfaceCard,
    this.borderColor = AppTheme.border,
    this.radius = AppTheme.radiusXl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: borderColor),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: AppTheme.cardShadow,
      ),
      child: child,
    );
  }
}

class Eyebrow extends StatelessWidget {
  final String text;

  const Eyebrow(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(), style: AppTheme.eyebrow);
}

class InitialsAvatar extends StatelessWidget {
  final String initials;
  final double size;

  const InitialsAvatar(this.initials, {super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: AppTheme.accentTint, shape: BoxShape.circle),
      child: Text(initials,
          style: TextStyle(fontSize: size / 3, fontWeight: FontWeight.w700, color: AppTheme.accentHover)),
    );
  }
}

/// Segmented row of choices (role picker, queue filters).
class ChoiceRow<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;
  final double height;

  const ChoiceRow({
    super.key,
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.height = 44,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final v in values) ...[
          if (v != values.first) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              button: true,
              selected: v == selected,
              child: Material(
                color: v == selected ? AppTheme.accent : AppTheme.surfaceCard,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: v == selected ? AppTheme.accent : AppTheme.borderInput),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onSelected(v),
                  child: SizedBox(
                    height: height,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            label(v),
                            style: TextStyle(
                              fontSize: height < 40 ? 12 : 14,
                              fontWeight: FontWeight.w600,
                              color: v == selected ? AppTheme.accentInk : AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Labelled text field matching the auth forms in the design.
class LabeledField extends StatelessWidget {
  final String label;
  final Widget? trailing;
  final String? initialValue;
  final bool obscure;
  final TextInputType? keyboardType;
  final String? hint;
  final List<String>? autofillHints;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;

  final int maxLines;

  /// Shown inside the field on the right, such as a Show / Hide toggle.
  final Widget? suffix;

  const LabeledField({
    super.key,
    required this.label,
    this.trailing,
    this.initialValue,
    this.obscure = false,
    this.keyboardType,
    this.hint,
    this.autofillHints,
    this.validator,
    this.onChanged,
    this.suffix,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textBody)),
            ),
            if (trailing != null) trailing!,
          ],
        ),
        const SizedBox(height: 7),
        TextFormField(
          initialValue: initialValue,
          obscureText: obscure,
          maxLines: maxLines,
          keyboardType: keyboardType,
          autofillHints: autofillHints,
          validator: validator,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: suffix == null ? null : Padding(padding: const EdgeInsets.only(right: 6), child: suffix),
            suffixIconConstraints: const BoxConstraints(minHeight: 40),
          ),
        ),
      ],
    );
  }
}

/// A primary button that shows a spinner and ignores taps while its work runs.
class AsyncButton extends StatefulWidget {
  final Future<void> Function()? onPressed;
  final String label;
  final ButtonStyle? style;

  const AsyncButton(this.label, {super.key, required this.onPressed, this.style});

  @override
  State<AsyncButton> createState() => _AsyncButtonState();
}

class _AsyncButtonState extends State<AsyncButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: widget.style,
      onPressed: _busy || widget.onPressed == null ? null : _run,
      child: _busy
          ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
          : Text(widget.label),
    );
  }
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// A text link in the accent color.
class LinkText extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final double fontSize;

  const LinkText(this.text, {super.key, required this.onTap, this.fontSize = 14});

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Text(text, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600, color: AppTheme.accent)),
      ),
    );
  }
}

/// Live SLA countdown pill: grey while on track, amber within four hours of
/// the deadline, red once overdue (PRACFIELD-22). Renders nothing when the
/// request has no open SLA.
class SlaBadge extends StatefulWidget {
  final ServiceRequest request;
  final bool compact;

  const SlaBadge({super.key, required this.request, this.compact = false});

  @override
  State<SlaBadge> createState() => _SlaBadgeState();
}

class _SlaBadgeState extends State<SlaBadge> {
  late final Timer _tick = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));

  @override
  void initState() {
    super.initState();
    _tick; // start the countdown
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final state = widget.request.slaState(now);
    if (state == null) return const SizedBox.shrink();
    final left = widget.request.slaRemaining(now)!;
    final text = state == SlaState.overdue
        ? 'Overdue ${formatDuration(left)}'
        : widget.compact
            ? formatDuration(left)
            : 'SLA ${formatDuration(left)}';
    return Pill(label: text, foreground: state.foreground, background: state.background);
  }
}
