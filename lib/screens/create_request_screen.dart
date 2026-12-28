import 'package:flutter/material.dart';
import '../app/app_state.dart';
import '../models/service_request.dart';
import '../models/user_role.dart';
import '../theme/app_theme.dart';
import 'attach_photos_screen.dart';

/// PRACFIELD-9 — Create Service Request.
class CreateRequestScreen extends StatefulWidget {
  /// Pre-fills the equipment field, e.g. when reporting from My equipment.
  final String? equipment;

  const CreateRequestScreen({super.key, this.equipment});

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  RequestCategory _category = RequestCategory.hvac;
  late final _equipmentController = TextEditingController(text: widget.equipment);
  final _descriptionController = TextEditingController();
  final _siteController = TextEditingController();
  String? _customerId;
  String? _error;

  /// The demo files every request under one customer and site.
  late final bool _demo = AppScope.read(context).isDemo;
  late final bool _choosesCustomer = !_demo && AppScope.read(context).role == UserRole.dispatcher;

  void _next() {
    final site = _siteController.text.trim();
    final error = _choosesCustomer && _customerId == null
        ? 'Choose the customer.'
        : !_demo && site.isEmpty
            ? 'Say where the equipment is.'
            : null;
    setState(() => _error = error);
    if (error != null) return;
    final equipment = _equipmentController.text.trim();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AttachPhotosScreen(
          equipment: equipment.isEmpty ? 'New equipment' : equipment,
          category: _category,
          description: _descriptionController.text.trim(),
          site: _demo ? null : site,
          customerId: _customerId,
        ),
      ),
    );
  }

  static const _label = TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textSecondary);

  @override
  void dispose() {
    _equipmentController.dispose();
    _descriptionController.dispose();
    _siteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfacePage,
      appBar: AppBar(
        title: const Text('New request'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 20),
            child: Center(child: Text('Step 1 of 2', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary))),
          ),
        ],
      ),
      body: SafeArea(
        // Keeps the form a comfortable width in a desktop browser.
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("What's the problem?",
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                  const SizedBox(height: 4),
                  const Text("Tell us about the equipment and we'll get a technician on it.",
                      style: TextStyle(fontSize: 14, color: AppTheme.textSecondary)),
                  const SizedBox(height: 22),
                  if (_choosesCustomer) ...[
                    const Text('Customer', style: _label),
                    const SizedBox(height: 4),
                    DropdownButtonFormField<String>(
                      hint: const Text('Choose the customer'),
                      items: [
                        for (final (id, name) in AppScope.read(context).customerAccounts)
                          DropdownMenuItem(value: id, child: Text(name)),
                      ],
                      onChanged: (id) => _customerId = id,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (!_demo) ...[
                    const Text('Site', style: _label),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _siteController,
                      decoration: const InputDecoration(hintText: 'Building and room'),
                    ),
                    const SizedBox(height: 16),
                  ],
                  const Text('Equipment',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                  const SizedBox(height: 4),
                  TextField(
                      controller: _equipmentController,
                      decoration: const InputDecoration(hintText: 'e.g. HVAC unit, Water heater')),
                  const SizedBox(height: 16),
                  const Text('Category',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                  const SizedBox(height: 8),
                  Row(
                    children: RequestCategory.values.map((cat) {
                      final selected = cat == _category;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => setState(() => _category = cat),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                              decoration: BoxDecoration(
                                color: selected ? AppTheme.accent : AppTheme.surfaceCard,
                                border: Border.all(
                                    color: selected ? AppTheme.accent : AppTheme.border, width: selected ? 2 : 1),
                                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                              ),
                              child: Column(
                                children: [
                                  Icon(cat.icon,
                                      size: 18, color: selected ? AppTheme.accentInk : AppTheme.textSecondary),
                                  const SizedBox(height: 4),
                                  Text(cat.label,
                                      style: TextStyle(
                                          fontSize: 11, color: selected ? AppTheme.accentInk : AppTheme.textSecondary)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text('Describe the problem',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppTheme.textSecondary)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: _descriptionController,
                    minLines: 6,
                    maxLines: 12,
                    decoration: const InputDecoration(hintText: "What's wrong, and when did you first notice it?"),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: const TextStyle(fontSize: 13, color: AppTheme.danger)),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _next,
                    child: const Text('Next: Add photos'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
