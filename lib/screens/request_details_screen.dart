import 'package:flutter/material.dart';
import '../models/service_request.dart';
import '../theme/app_theme.dart';

/// PRACFIELD-11 — View Service Request Details.
///
/// Defaults to a sample request when opened from a spot in the app (like
/// the Jobs Feed) that doesn't carry a specific request through yet.
class RequestDetailsScreen extends StatelessWidget {
  final ServiceRequest? request;

  const RequestDetailsScreen({super.key, this.request});

  @override
  Widget build(BuildContext context) {
    final req = request ?? ServiceRequest.sample[1];
    final steps = [RequestStatus.newRequest, RequestStatus.inProgress, RequestStatus.completed];
    final currentIndex = steps.indexOf(req.status);

    return Scaffold(
      backgroundColor: AppTheme.surfacePage,
      appBar: AppBar(title: const Text('Request details')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(req.id, style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                        const SizedBox(height: 2),
                        Text(req.equipment,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(color: req.status.color, borderRadius: BorderRadius.circular(AppTheme.radiusPill)),
                    child: Text(req.status.label,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text('Created ${_formatDate(req.createdAt)}', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              const SizedBox(height: 20),
              _Card(
                title: 'PROBLEM DESCRIPTION',
                child: Text(
                  req.problemDescription.isEmpty ? 'No description provided.' : req.problemDescription,
                  style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary, height: 1.5),
                ),
              ),
              const SizedBox(height: 16),
              _Card(
                title: 'ASSIGNED TECHNICIAN',
                child: req.technicianName == null
                    ? const Text('Not yet assigned — a dispatcher will pick this up shortly.',
                        style: TextStyle(fontSize: 13, color: AppTheme.textSecondary))
                    : Row(
                        children: [
                          CircleAvatar(
                            radius: 19,
                            backgroundColor: AppTheme.technician,
                            child: Text(_initials(req.technicianName!),
                                style: const TextStyle(color: AppTheme.technicianInk, fontSize: 13, fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(req.technicianName!,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                              if (req.eta != null)
                                Text('ETA ${req.eta}', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                            ],
                          ),
                        ],
                      ),
              ),
              if (req.photoCount > 0) ...[
                const SizedBox(height: 16),
                _Card(
                  title: 'PHOTOS',
                  child: Row(
                    children: List.generate(
                      req.photoCount,
                      (i) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(color: AppTheme.accentTint, borderRadius: BorderRadius.circular(8)),
                          child: const Icon(Icons.image_outlined, color: AppTheme.accentHover, size: 20),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceCard,
                  border: Border.all(color: AppTheme.border),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < steps.length; i++) ...[
                      Column(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: i <= currentIndex ? steps[i].color : AppTheme.border,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            steps[i].label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: i == currentIndex ? FontWeight.w600 : FontWeight.normal,
                              color: i == currentIndex ? AppTheme.textPrimary : AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                      if (i != steps.length - 1)
                        Expanded(
                          child: Container(
                            height: 2,
                            margin: const EdgeInsets.only(bottom: 14),
                            color: i < currentIndex ? steps[i + 1].color : AppTheme.border,
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
  }

  static String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

class _Card extends StatelessWidget {
  final String title;
  final Widget child;

  const _Card({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        border: Border.all(color: AppTheme.border),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textMuted)),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
