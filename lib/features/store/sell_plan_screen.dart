import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;
import 'package:crossgym/core/i18n.dart';

import '../../core/tokens.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../profile/photo_picker.dart';

class SellPlanScreen extends StatefulWidget {
  const SellPlanScreen({super.key});

  @override
  State<SellPlanScreen> createState() => _SellPlanScreenState();
}

class _SellPlanScreenState extends State<SellPlanScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _weeks = TextEditingController(text: '4');
  final _price = TextEditingController(text: '0');
  WorkoutType _type = WorkoutType.gym;
  Uint8List? _image;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _weeks.dispose();
    _price.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    AppScope.of(context).publishPlan(
      title: _title.text.trim(),
      description: _description.text.trim(),
      type: _type,
      weeks: int.parse(_weeks.text.trim()),
      priceUsd: double.parse(_price.text.trim()),
      image: _image,
    );
    Navigator.of(context).pop();
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sell a plan')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: _image == null
                    ? const ColoredBox(
                        color: AppColors.container,
                        child: Center(
                          child: Icon(Icons.image_outlined,
                              size: 40, color: AppColors.gray400),
                        ),
                      )
                    : Image.memory(_image!, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final png = await pickPhoto(context, square: false);
                    if (png != null && mounted) setState(() => _image = png);
                  },
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(_image == null ? 'Add photo' : 'Change photo'),
                ),
                if (_image != null) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => setState(() => _image = null),
                    child: const Text('Remove'),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
              textInputAction: TextInputAction.next,
              validator: _required,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 3,
              validator: _required,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<WorkoutType>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Workout type'),
              items: [
                for (final t in WorkoutType.values)
                  DropdownMenuItem(value: t, child: Text(t.label)),
              ],
              onChanged: (t) => setState(() => _type = t ?? _type),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _weeks,
              decoration: const InputDecoration(labelText: 'Length (weeks)'),
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                return (n == null || n < 1 || n > 52) ? '1 to 52' : null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _price,
              decoration:  InputDecoration(
                labelText: tr(context, 'Price (USD, 0 for free)'),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                final n = double.tryParse((v ?? '').trim());
                return (n == null || n < 0) ? 'Enter 0 or more' : null;
              },
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _submit, child: const Text('Publish')),
          ],
        ),
      ),
    );
  }
}
