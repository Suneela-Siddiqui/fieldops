import 'dart:async';

import 'package:flutter/material.dart';
import '../../../app/device.dart';
import '../../../theme/app_theme.dart';

/// One photo being sent with a new request.
class PhotoUpload {
  final PickedPhoto photo;
  final String note;
  double progress = 0;
  bool failed = false;

  PhotoUpload(this.photo, this.note);

  String get name => photo.name;
  double get sizeMb => photo.sizeMb;

  bool get done => progress >= 1 && !failed;
  bool get uploading => !done && !failed;
}

/// Step 3 of Report a fault (PRACFIELD-43): take or choose up to six
/// photos, watch each upload, retry one that fails, then submit or skip.
///
/// Photos come from the device camera or library (PRACFIELD-48). In the demo
/// the uploads are simulated here; with a backend they are sent on submit,
/// once the request they belong to exists.
class PhotoUploadStep extends StatefulWidget {
  static const maxPhotos = 6;
  static const maxSizeMb = 10;

  final Future<void> Function(List<PickedPhoto> photos) onSubmit;

  final bool simulate;

  /// Every third photo loses its connection part way, so the retry path
  /// can be seen in a demo. Tests turn it off.
  final bool simulateFailures;

  const PhotoUploadStep({super.key, required this.onSubmit, this.simulate = true, this.simulateFailures = true});

  @override
  State<PhotoUploadStep> createState() => _PhotoUploadStepState();
}

class _PhotoUploadStepState extends State<PhotoUploadStep> {
  final List<PhotoUpload> _photos = [];
  final Map<PhotoUpload, Timer> _timers = {};
  bool _submitting = false;

  Future<void> _submit(List<PickedPhoto> photos) async {
    setState(() => _submitting = true);
    await widget.onSubmit(photos);
    if (mounted) setState(() => _submitting = false);
  }

  @override
  void dispose() {
    for (final t in _timers.values) {
      t.cancel();
    }
    super.dispose();
  }

  Future<void> _add({required bool camera}) async {
    if (_photos.length >= PhotoUploadStep.maxPhotos) return;
    final messenger = ScaffoldMessenger.of(context);
    final picked = await DeviceScope.of(context).pickPhoto(camera: camera);
    if (picked == null || !mounted) return;
    if (picked.sizeMb > PhotoUploadStep.maxSizeMb) {
      messenger
          .showSnackBar(SnackBar(content: Text('${picked.name} is ${picked.sizeMb} MB. Photos can be up to 10 MB.')));
      return;
    }
    final photo = PhotoUpload(picked, camera ? 'Camera photo' : 'From photo library');
    if (!widget.simulate) photo.progress = 1;
    setState(() => _photos.add(photo));
    if (!widget.simulate) return;
    _upload(photo, failAt: widget.simulateFailures && _photos.length % 3 == 0 ? 0.34 : null);
  }

  void _upload(PhotoUpload photo, {double? failAt}) {
    _timers[photo]?.cancel();
    _timers[photo] = Timer.periodic(const Duration(milliseconds: 120), (t) {
      if (!mounted) return t.cancel();
      setState(() {
        photo.progress = (photo.progress + 0.17).clamp(0, 1);
        if (failAt != null && photo.progress >= failAt) photo.failed = true;
      });
      if (photo.failed || photo.done) {
        t.cancel();
        _timers.remove(photo);
      }
    });
  }

  void _retry(PhotoUpload photo) {
    setState(() {
      photo.failed = false;
      photo.progress = 0;
    });
    _upload(photo);
  }

  void _remove(PhotoUpload photo) {
    _timers.remove(photo)?.cancel();
    setState(() => _photos.remove(photo));
  }

  @override
  Widget build(BuildContext context) {
    final busy = _photos.any((p) => p.uploading);
    final failed = _photos.any((p) => p.failed);
    final full = _photos.length >= PhotoUploadStep.maxPhotos;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _SourceButton(
                      icon: Icons.photo_camera_outlined,
                      label: 'Take photo',
                      onTap: full ? null : () => _add(camera: true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SourceButton(
                      icon: Icons.photo_library_outlined,
                      label: 'Choose from library',
                      onTap: full ? null : () => _add(camera: false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              for (final p in _photos) ...[
                _UploadRow(
                    photo: p,
                    doneLabel: widget.simulate ? 'Uploaded' : 'Ready',
                    onRetry: () => _retry(p),
                    onRemove: () => _remove(p)),
                const SizedBox(height: 10),
              ],
              if (!full)
                InkWell(
                  onTap: () => _add(camera: false),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  child: Container(
                    height: 64,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppTheme.borderInput),
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    ),
                    child: const Icon(Icons.add, color: AppTheme.textMuted),
                  ),
                ),
              const SizedBox(height: 10),
              Text(
                'Up to ${PhotoUploadStep.maxPhotos} photos, ${PhotoUploadStep.maxSizeMb} MB each'
                '${_photos.isEmpty ? '' : ' · ${_photos.length} added'}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppTheme.border))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (failed)
                const Padding(
                  padding: EdgeInsets.only(bottom: 10),
                  child: Text('Retry or remove the photo that failed to send.',
                      style: TextStyle(fontSize: 13, color: AppTheme.danger)),
                ),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: OutlinedButton(
                      onPressed: _submitting ? null : () => _submit(const []),
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                      child: const Text('Skip'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: ElevatedButton(
                      onPressed:
                          busy || failed || _submitting ? null : () => _submit([for (final p in _photos) p.photo]),
                      style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                      child: Text(_submitting ? 'Sending…' : (busy ? 'Uploading…' : 'Submit request')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SourceButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _SourceButton({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.accentTint,
      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: onTap == null ? AppTheme.textMuted : AppTheme.accent),
              const SizedBox(height: 6),
              Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: onTap == null ? AppTheme.textMuted : AppTheme.accentHover)),
            ],
          ),
        ),
      ),
    );
  }
}

class _UploadRow extends StatelessWidget {
  final PhotoUpload photo;
  final String doneLabel;
  final VoidCallback onRetry;
  final VoidCallback onRemove;

  const _UploadRow({required this.photo, required this.doneLabel, required this.onRetry, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final p = photo;
    final (state, color, note) = p.failed
        ? ('Failed', AppTheme.danger, 'Connection lost — tap to retry')
        : p.done
            ? (doneLabel, AppTheme.success, '${p.sizeMb} MB · ${p.note}')
            : ('${(p.progress * 100).round()}%', AppTheme.accent, 'Uploading · ${p.note}');
    return Material(
      color: AppTheme.surfaceCard,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: p.failed ? AppTheme.dangerTint : AppTheme.border),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: p.failed ? onRetry : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                    color: AppTheme.surfaceSelected, borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
                child: const Icon(Icons.image_outlined, color: AppTheme.textMuted),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(p.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        ),
                        Text(state, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: p.progress,
                        minHeight: 4,
                        color: color,
                        backgroundColor: AppTheme.border,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(note, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Remove ${p.name}',
                onPressed: onRemove,
                icon: const Icon(Icons.close, size: 18, color: AppTheme.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
