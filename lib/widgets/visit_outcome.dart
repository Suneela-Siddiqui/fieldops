import 'package:flutter/material.dart';
import '../models/service_request.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// One choice of how the visit went.
class OutcomeOption extends StatelessWidget {
  final VisitOutcome outcome;
  final bool selected;
  final VoidCallback onTap;

  const OutcomeOption({super.key, required this.outcome, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppTheme.accentTintStrong : AppTheme.surfaceCard,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: selected ? AppTheme.accent : AppTheme.border, width: selected ? 1.5 : 1),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Row(
            children: [
              Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: selected ? AppTheme.accent : AppTheme.textMuted),
              const SizedBox(width: 12),
              Expanded(
                child: Text(outcome.label,
                    style: TextStyle(fontSize: 15, fontWeight: selected ? FontWeight.w600 : FontWeight.w500)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the engineer did on the latest visit (PRACFIELD-77), for the
/// customer and dispatch to read.
class VisitReportCard extends StatelessWidget {
  final ServiceRequest request;

  const VisitReportCard({super.key, required this.request});

  static bool hasReport(ServiceRequest r) => r.outcome != null && (r.workSummary ?? '').isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final signer = r.signedOffBy ?? '';
    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      radius: AppTheme.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('What we did', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(r.outcome!.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(r.workSummary!, style: const TextStyle(fontSize: 14, height: 1.55, color: AppTheme.textBody)),
          if (r.outcome!.needsSignature && signer.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Signed off by $signer', style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          ],
        ],
      ),
    );
  }
}
