import 'package:flutter/material.dart';
import '../../../models/service_request.dart';
import '../../../widgets/common.dart';
import '../../auth/validators.dart';

typedef NewEquipment = ({String name, String site, RequestCategory category});

/// Describes equipment that isn't registered yet (PRACFIELD-73), so a new
/// customer can report their first fault.
class NewEquipmentSheet extends StatefulWidget {
  const NewEquipmentSheet({super.key});

  @override
  State<NewEquipmentSheet> createState() => _NewEquipmentSheetState();
}

class _NewEquipmentSheetState extends State<NewEquipmentSheet> {
  String _name = '', _site = '';
  RequestCategory _category = RequestCategory.hvac;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        child: Builder(
          builder: (context) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('What needs fixing?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              LabeledField(
                label: 'Equipment',
                hint: 'e.g. Boiler, Front door lock',
                onChanged: (v) => _name = v,
                validator: (v) => Validators.required(v, 'equipment'),
              ),
              const SizedBox(height: 14),
              LabeledField(
                label: 'Where is it?',
                hint: 'Building and room',
                onChanged: (v) => _site = v,
                validator: (v) => Validators.required(v, 'site'),
              ),
              const SizedBox(height: 14),
              ChoiceRow<RequestCategory>(
                values: RequestCategory.values,
                selected: _category,
                label: (c) => c.label,
                onSelected: (c) => setState(() => _category = c),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  if (!Form.of(context).validate()) return;
                  Navigator.of(context).pop((name: _name.trim(), site: _site.trim(), category: _category));
                },
                child: const Text('Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
