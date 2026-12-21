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

/// The teal square that stands in for the FieldOps logo.
class BrandMark extends StatelessWidget {
  final double size;
  final Color textColor;

  const BrandMark({super.key, this.size = 28, this.textColor = AppTheme.textPrimary});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: AppTheme.accent, borderRadius: BorderRadius.circular(9)),
        ),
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
          keyboardType: keyboardType,
          autofillHints: autofillHints,
          validator: validator,
          onChanged: onChanged,
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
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

/// "Today 14:26", "Tomorrow 09:00" or "24 Sep 14:26".
String formatDeadline(DateTime t, DateTime now) {
  String two(int n) => n.toString().padLeft(2, '0');
  final time = '${two(t.hour)}:${two(t.minute)}';
  final days = DateTime(t.year, t.month, t.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  if (days == 0) return 'Today $time';
  if (days == 1) return 'Tomorrow $time';
  if (days == -1) return 'Yesterday $time';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${t.day} ${months[t.month - 1]} $time';
}
