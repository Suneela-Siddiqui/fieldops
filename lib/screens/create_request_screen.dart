import 'package:flutter/material.dart';
import '../models/service_request.dart';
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

  @override
  void dispose() {
    _equipmentController.dispose();
    _descriptionController.dispose();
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
            child: Padding(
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
                  Expanded(
                    child: TextField(
                      controller: _descriptionController,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      decoration: const InputDecoration(hintText: "What's wrong, and when did you first notice it?"),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => AttachPhotosScreen(
                          equipment: _equipmentController.text.trim().isEmpty
                              ? 'New equipment'
                              : _equipmentController.text.trim(),
                          category: _category,
                          description: _descriptionController.text.trim(),
                        ),
                      ),
                    ),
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
