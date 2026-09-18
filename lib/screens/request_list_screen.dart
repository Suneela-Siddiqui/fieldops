import 'package:flutter/material.dart';
import '../models/service_request.dart';
import '../theme/app_theme.dart';
import 'create_request_screen.dart';
import 'request_details_screen.dart';

/// PRACFIELD-10 — View Service Request List ("My Requests").
class RequestListScreen extends StatelessWidget {
  const RequestListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final requests = List<ServiceRequest>.from(ServiceRequest.sample)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Scaffold(
      backgroundColor: AppTheme.surfacePage,
      appBar: AppBar(title: const Text('My requests')),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.accent,
        foregroundColor: AppTheme.accentInk,
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CreateRequestScreen())),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: requests.isEmpty
            ? const Center(
                child: Text('No requests yet.', style: TextStyle(color: AppTheme.textSecondary)),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                itemCount: requests.length + 1,
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Text('${requests.length} requests · most recent first',
                          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                    );
                  }
                  final req = requests[i - 1];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GestureDetector(
                      onTap: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => RequestDetailsScreen(request: req))),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceCard,
                          border: Border.all(color: AppTheme.border),
                          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(color: req.category.tint, borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
                              child: Icon(req.category.icon, color: req.category.onTint, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(req.equipment,
                                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                                  Text('${req.id} · ${_relativeDate(req.createdAt)}',
                                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: req.status.color, borderRadius: BorderRadius.circular(AppTheme.radiusPill)),
                              child: Text(req.status.label,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  static String _relativeDate(DateTime date) {
    final diff = DateTime.now().difference(date).inDays;
    if (diff <= 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 14) return '$diff days ago';
    return '${date.month}/${date.day}';
  }
}
