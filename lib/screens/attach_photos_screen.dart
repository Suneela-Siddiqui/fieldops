import 'package:flutter/material.dart';
import '../models/service_request.dart';
import '../theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import '../app/app_state.dart';
import '../app/device.dart';
import '../app/router.dart';
import '../widgets/common.dart';

/// PRACFIELD-12 — Attach Photos to Service Request.
///
/// Step 2 of the create-request flow started in [CreateRequestScreen].
/// The demo starts with two placeholder photos and adds more on tap. With a
/// backend, Add opens the file picker and the photos are uploaded on submit.
class AttachPhotosScreen extends StatefulWidget {
  final String equipment;
  final RequestCategory category;
  final String description;

  /// Null in the demo.
  final String? site;
  final String? customerId;

  const AttachPhotosScreen({
    super.key,
    required this.equipment,
    required this.category,
    required this.description,
    this.site,
    this.customerId,
  });

  @override
  State<AttachPhotosScreen> createState() => _AttachPhotosScreenState();
}

class _AttachPhotosScreenState extends State<AttachPhotosScreen> {
  static const maxPhotos = 6;

  late final bool _demo = AppScope.read(context).isDemo;
  late final List<PickedPhoto> _photos = _demo ? [_placeholder(), _placeholder()] : [];
  int _nextPlaceholder = 5100;

  PickedPhoto _placeholder() => PickedPhoto('IMG_${_nextPlaceholder++}.jpg', 2.4);
  bool _submitted = false;
  bool _uploadFailed = false;
  String? _createdId;

  Future<void> _addPhoto() async {
    if (_photos.length >= maxPhotos) return;
    final photo = _demo ? _placeholder() : await DeviceScope.of(context).pickPhoto(camera: false);
    if (photo == null || !mounted) return;
    if (photo.sizeMb > 10) return showMessage(context, '${photo.name} is over 10 MB.');
    setState(() => _photos.add(photo));
  }

  void _removePhoto(PickedPhoto photo) => setState(() => _photos.remove(photo));

  Future<void> _submit() async {
    // Simulated upload failure so the "informed if an upload fails"
    // acceptance criterion has somewhere to show up in the demo.
    if (_demo && _photos.length > 5) {
      setState(() => _uploadFailed = true);
      return;
    }
    final app = AppScope.read(context);
    final created = await app.createRequest(
      equipmentName: widget.equipment,
      category: widget.category,
      description: widget.description,
      site: widget.site ?? 'Meridian House',
      customerId: widget.customerId,
      photos: _photos,
    );
    if (created == null || !mounted) return;
    setState(() {
      _uploadFailed = false;
      _submitted = true;
      _createdId = created.id;
    });
  }

  /// Closes both steps of the form, then shows the queue underneath.
  void _finish() {
    final router = GoRouter.of(context);
    Navigator.of(context).popUntil((route) => route.settings is Page);
    router.go(AppRoutes.requests);
  }

  @override
  Widget build(BuildContext context) {
    // Once submitted, going back must not reopen the filled-in form, where
    // the same request could be sent twice.
    return PopScope(
      canPop: !_submitted,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finish();
      },
      child: _buildPage(context),
    );
  }

  Widget _buildPage(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfacePage,
      appBar: AppBar(
        automaticallyImplyLeading: !_submitted,
        title: Text(_submitted ? 'Request sent' : 'Add photos'),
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
            for (final photo in _photos)
              Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(color: AppTheme.accentTint, borderRadius: BorderRadius.circular(12)),
                    clipBehavior: Clip.antiAlias,
                    alignment: Alignment.center,
                    child: photo.bytes == null
                        ? const Icon(Icons.image_outlined, color: AppTheme.accentHover, size: 26)
                        : Image.memory(photo.bytes!,
                            width: double.infinity, height: double.infinity, fit: BoxFit.cover),
                  ),
                  Positioned(
                    top: 5,
                    right: 5,
                    child: GestureDetector(
                      onTap: () => _removePhoto(photo),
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
            if (_photos.length < maxPhotos)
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
        AsyncButton('Submit request', onPressed: _submit),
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
          onPressed: _finish,
          child: const Text('Back to requests'),
        ),
      ],
    );
  }
}
