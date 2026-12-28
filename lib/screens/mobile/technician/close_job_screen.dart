import 'package:flutter/material.dart';
import '../../../app/app_state.dart';
import '../../../app/device.dart';
import '../../../models/service_request.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/common.dart';

/// Close the job on the technician's phone (PRACFIELD-47): the outcome,
/// what was done, after photos and the customer's signature.
class CloseJobScreen extends StatefulWidget {
  final String requestId;

  /// Called after the job is submitted.
  final VoidCallback onClosed;

  const CloseJobScreen({super.key, required this.requestId, required this.onClosed});

  @override
  State<CloseJobScreen> createState() => _CloseJobScreenState();
}

class _CloseJobScreenState extends State<CloseJobScreen> {
  VisitOutcome _outcome = VisitOutcome.fixed;
  late final _summary = TextEditingController(text: AppScope.read(context).byId(widget.requestId)?.diagnosis);
  final _signer = TextEditingController();
  final _signature = SignatureController();
  final List<PickedPhoto> _afterPhotos = [];
  bool _showErrors = false;
  bool _signing = false;

  @override
  void dispose() {
    _summary.dispose();
    _signer.dispose();
    _signature.dispose();
    super.dispose();
  }

  List<String> _problems(ServiceRequest r) => [
        if (_summary.text.trim().length < 10) 'Say what you did, in a sentence or two.',
        if (_outcome == VisitOutcome.fixed && !r.canResolve)
          'Finish the checklist first: ${r.missingChecks.map((c) => c.label).join(', ')}.',
        if (_outcome.needsSignature && _signature.isEmpty) 'Ask the customer to sign.',
        if (_outcome.needsSignature && _signer.text.trim().isEmpty) "Add the customer's name.",
      ];

  Future<void> _addAfterPhoto() async {
    final picked = await DeviceScope.of(context).pickPhoto(camera: true);
    if (picked != null && mounted) setState(() => _afterPhotos.add(picked));
  }

  Future<void> _submit(ServiceRequest r) async {
    FocusScope.of(context).unfocus();
    if (_problems(r).isNotEmpty) {
      setState(() => _showErrors = true);
      return;
    }
    final closed = await AppScope.read(context).closeVisit(
      r.id,
      outcome: _outcome,
      summary: _summary.text.trim(),
      signedBy: _outcome.needsSignature ? _signer.text.trim() : null,
      afterPhotos: _afterPhotos,
    );
    if (!closed || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(_outcome == VisitOutcome.needsParts
              ? '${r.id} is on parts hold. Dispatch will book the return visit.'
              : '${r.id} closed. The customer can see it in their app.')),
    );
    widget.onClosed();
  }

  @override
  Widget build(BuildContext context) {
    final r = AppScope.of(context).byId(widget.requestId)!;
    final onSite = r.startedAt == null ? null : DateTime.now().difference(r.startedAt!);
    final problems = _showErrors ? _problems(r) : const <String>[];

    return Scaffold(
      backgroundColor: AppTheme.surfacePage,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Complete visit'),
            Text(
              onSite == null ? r.id : '${r.id} · on site ${formatDuration(onSite)}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                physics: _signing ? const NeverScrollableScrollPhysics() : null,
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                children: [
                  const _Heading('Outcome'),
                  for (final o in VisitOutcome.values) ...[
                    _OutcomeOption(
                      outcome: o,
                      selected: o == _outcome,
                      onTap: () => setState(() => _outcome = o),
                    ),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 14),
                  const _Heading('What you did'),
                  TextField(
                    controller: _summary,
                    minLines: 3,
                    maxLines: 6,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontSize: 15, height: 1.5),
                    decoration: const InputDecoration(hintText: 'What you found, fixed or replaced'),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Expanded(child: _Heading('After photos')),
                      Text('${_afterPhotos.length} added',
                          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in _afterPhotos)
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceSelected,
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                          ),
                          child: Tooltip(
                              message: p.name, child: const Icon(Icons.image_outlined, color: AppTheme.textMuted)),
                        ),
                      InkWell(
                        onTap: _addAfterPhoto,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            border: Border.all(color: AppTheme.borderInput),
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                          ),
                          child: const Tooltip(
                            message: 'Add after photo',
                            child: Icon(Icons.add_a_photo_outlined, color: AppTheme.textMuted),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_outcome.needsSignature) ...[
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        const Expanded(child: _Heading('Customer sign-off')),
                        ListenableBuilder(
                          listenable: _signature,
                          builder: (_, __) => _signature.isEmpty
                              ? const SizedBox.shrink()
                              : TextButton(onPressed: _signature.clear, child: const Text('Clear')),
                        ),
                      ],
                    ),
                    TextField(
                      controller: _signer,
                      textCapitalization: TextCapitalization.words,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(hintText: "Customer's name"),
                    ),
                    const SizedBox(height: 10),
                    SignaturePad(controller: _signature, onSigning: (v) => setState(() => _signing = v)),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: const BoxDecoration(
                color: AppTheme.surfaceCard,
                border: Border(top: BorderSide(color: AppTheme.border)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Shown next to the button so they can't be scrolled out of sight.
                  for (final p in problems)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(p, style: const TextStyle(fontSize: 13, height: 1.4, color: AppTheme.danger)),
                    ),
                  if (problems.isNotEmpty) const SizedBox(height: 4),
                  AsyncButton(
                    _outcome == VisitOutcome.needsParts ? 'Submit and put on parts hold' : 'Submit and close job',
                    onPressed: () => _submit(r),
                    style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;

  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      );
}

class _OutcomeOption extends StatelessWidget {
  final VisitOutcome outcome;
  final bool selected;
  final VoidCallback onTap;

  const _OutcomeOption({required this.outcome, required this.selected, required this.onTap});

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

/// Strokes drawn on a [SignaturePad].
class SignatureController extends ChangeNotifier {
  final List<List<Offset>> _strokes = [];

  List<List<Offset>> get strokes => List.unmodifiable(_strokes);

  /// A tap or a tiny scribble is not a signature.
  bool get isEmpty => _strokes.fold<int>(0, (n, s) => n + s.length) < 4;

  void start(Offset p) {
    _strokes.add([p]);
    notifyListeners();
  }

  void extend(Offset p) {
    if (_strokes.isEmpty) return start(p);
    _strokes.last.add(p);
    notifyListeners();
  }

  void clear() {
    _strokes.clear();
    notifyListeners();
  }
}

/// A box the customer signs with a finger.
class SignaturePad extends StatelessWidget {
  final SignatureController controller;

  /// True while a finger is down, so the page can stop scrolling.
  final ValueChanged<bool>? onSigning;

  const SignaturePad({super.key, required this.controller, this.onSigning});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Signature pad',
      child: Container(
        height: 150,
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard,
          border: Border.all(color: AppTheme.borderInput),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          // Raw pointer events, so signing works inside a scrolling page.
          child: Listener(
            key: const ValueKey('signature-pad'),
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) {
              onSigning?.call(true);
              controller.start(e.localPosition);
            },
            onPointerMove: (e) => controller.extend(e.localPosition),
            onPointerUp: (_) => onSigning?.call(false),
            onPointerCancel: (_) => onSigning?.call(false),
            child: ListenableBuilder(
              listenable: controller,
              builder: (_, __) => CustomPaint(
                painter: _SignaturePainter(controller.strokes),
                child: controller.isEmpty
                    ? const Center(
                        child: Text('Tap and sign here', style: TextStyle(fontSize: 14, color: AppTheme.textMuted)),
                      )
                    : const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<List<Offset>> strokes;

  _SignaturePainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.textPrimary
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final s in strokes) {
      if (s.length == 1) {
        canvas.drawCircle(s.first, 1.2, paint..style = PaintingStyle.fill);
        paint.style = PaintingStyle.stroke;
        continue;
      }
      final path = Path()..moveTo(s.first.dx, s.first.dy);
      for (final p in s.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_SignaturePainter old) => true;
}
