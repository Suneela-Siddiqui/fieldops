import 'package:flutter/material.dart';
import '../models/service_request.dart';
import '../theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import '../app/app_state.dart';
import '../app/router.dart';

/// PRACFIELD-12 — Attach Photos to Service Request.
///
/// Step 2 of the create-request flow started in [CreateRequestScreen].
/// No real image picker is wired up (no platform plugin in this portfolio
/// build) — tapping "Add" appends a placeholder tile, and each tile can be
/// removed, which is enough to demonstrate the acceptance criteria around
/// adding/removing attachments before submitting.
class AttachPhotosScreen extends StatefulWidget {
  final String equipment;
  final RequestCategory category;
  final String description;

  const AttachPhotosScreen({
    super.key,
    required this.equipment,
    required this.category,
    required this.description,
  });

  @override
  State<AttachPhotosScreen> createState() => _AttachPhotosScreenState();
}

class _AttachPhotosScreenState extends State<AttachPhotosScreen> {
  final List<int> _photoIds = [1, 2];
  bool _submitted = false;
  bool _uploadFailed = false;
  String? _createdId;

  void _addPhoto() {
    if (_photoIds.length >= 6) return;
    setState(() => _photoIds.add((_photoIds.isEmpty ? 0 : _photoIds.last) + 1));
  }

  void _removePhoto(int id) => setState(() => _photoIds.remove(id));

  void _submit() {
    // Simulated upload failure so the "informed if an upload fails"
    // acceptance criterion has somewhere to show up in the UI.
    if (_photoIds.length > 5) {
      setState(() => _uploadFailed = true);
      return;
    }
    final created = AppScope.read(context).createRequest(
      equipmentName: widget.equipment,
      category: widget.category,
      description: widget.description,
      photoCount: _photoIds.length,
    );
    setState(() {
      _uploadFailed = false;
      _submitted = true;
      _createdId = created.id;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfacePage,
      appBar: AppBar(
        title: const Text('Add photos'),
        actions: [
          if (!_submitted)
            const Padding(
              padding: EdgeInsets.only(right: 20),
              child: Center(child: Text('Step 2 of 2', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary))),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: _submitted ? _buildConfirmation() : _buildPicker(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Show us the problem',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
        const SizedBox(height: 4),
        const Text('Add up to 6 photos so the technician knows what to expect. This step is optional.',
            style: TextStyle(fontSize: 14, color: AppTheme.textSecondary, height: 1.5)),
        const SizedBox(height: 22),
        if (_uploadFailed)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration:
                BoxDecoration(color: const Color(0xFFFEEBEC), borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
            child: const Text('One or more photos failed to upload. Remove a photo and try again.',
                style: TextStyle(fontSize: 13, color: AppTheme.danger)),
          ),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: [
            for (final id in _photoIds)
              Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(color: AppTheme.accentTint, borderRadius: BorderRadius.circular(12)),
                    child: const Center(child: Icon(Icons.image_outlined, color: AppTheme.accentHover, size: 26)),
                  ),
                  Positioned(
                    top: 5,
                    right: 5,
                    child: GestureDetector(
                      onTap: () => _removePhoto(id),
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), shape: BoxShape.circle),
                        child: const Icon(Icons.close, color: Colors.white, size: 12),
                      ),
                    ),
                  ),
                ],
              ),
            if (_photoIds.length < 6)
              GestureDetector(
                onTap: _addPhoto,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.border, width: 1.5),
                  ),
                  child: const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add, color: AppTheme.textMuted, size: 22),
                        SizedBox(height: 2),
                        Text('Add', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        const Spacer(),
        ElevatedButton(onPressed: _submit, child: const Text('Submit request')),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Back',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary, fontWeight: FontWeight.w600)),
          ),
        ),
      ],
    );
  }

  Widget _buildConfirmation() {
    return Column(
      children: [
        const Spacer(),
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(color: AppTheme.success, shape: BoxShape.circle),
          child: const Icon(Icons.check, color: Colors.white, size: 30),
        ),
        const SizedBox(height: 20),
        const Text('Request submitted!',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
        const SizedBox(height: 6),
        Text.rich(
          TextSpan(
            style: const TextStyle(fontSize: 14, color: AppTheme.textSecondary, height: 1.5),
            children: [
              const TextSpan(text: 'Your request '),
              TextSpan(
                text: _createdId ?? '',
                style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700),
              ),
              const TextSpan(text: ' has been created.'),
            ],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(color: AppTheme.accent, borderRadius: BorderRadius.circular(AppTheme.radiusPill)),
          child:
              const Text('New', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.accentInk)),
        ),
        const Spacer(),
        ElevatedButton(
          onPressed: () => context.go(AppRoutes.requests),
          child: const Text('Back to requests'),
        ),
      ],
    );
  }
}
