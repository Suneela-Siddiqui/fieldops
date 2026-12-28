import 'package:flutter/material.dart';
import '../models/service_request.dart';
import '../theme/app_theme.dart';

/// Fills its box with a photo (PRACFIELD-74), or an icon when there is no
/// file behind it, as in the demo. Tap to see the whole photo.
class PhotoThumb extends StatelessWidget {
  final Attachment attachment;

  const PhotoThumb(this.attachment, {super.key});

  @override
  Widget build(BuildContext context) {
    const icon = Center(child: Icon(Icons.image_outlined, color: AppTheme.textMuted, size: 28));
    final url = attachment.url;
    if (url == null) return icon;
    return Semantics(
      button: true,
      label: 'Open ${attachment.fileName}',
      child: GestureDetector(
        onTap: () => showDialog<void>(
          context: context,
          builder: (dialog) => Dialog(
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                InteractiveViewer(child: Image.network(url, errorBuilder: (_, __, ___) => icon)),
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton.filledTonal(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(dialog).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ],
            ),
          ),
        ),
        child: Image.network(
          url,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => icon,
        ),
      ),
    );
  }
}
