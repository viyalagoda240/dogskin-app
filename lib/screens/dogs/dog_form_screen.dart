import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/repository.dart';
import '../../models/dog.dart';
import '../../widgets/common.dart';

/// Add a new dog (dog == null) or edit an existing one.
class DogFormScreen extends StatefulWidget {
  final Dog? dog;
  const DogFormScreen({super.key, this.dog});
  @override
  State<DogFormScreen> createState() => _DogFormScreenState();
}

class _DogFormScreenState extends State<DogFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.dog?.name);
  late final _breed = TextEditingController(text: widget.dog?.breed);
  late final _weight = TextEditingController(text: widget.dog?.weightKg?.toString());
  late final _color = TextEditingController(text: widget.dog?.coatColor);
  late final _notes = TextEditingController(text: widget.dog?.notes);
  late String _sex = widget.dog?.sex ?? 'unknown';
  late bool? _neutered = widget.dog?.isNeutered;
  late DateTime? _dob = widget.dog?.dateOfBirth;
  File? _photo;
  bool _removePhoto = false;

  bool get _editing => widget.dog != null;

  @override
  void dispose() {
    for (final c in [_name, _breed, _weight, _color, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final x = await ImagePicker().pickImage(source: source, maxWidth: 1024, imageQuality: 85);
    if (x != null) setState(() {
      _photo = File(x.path);
      _removePhoto = false;
    });
  }

  void _photoOptions() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Take photo'), onTap: () {
            Navigator.pop(ctx);
            _pickPhoto(ImageSource.camera);
          }),
          ListTile(leading: const Icon(Icons.photo_library), title: const Text('Choose from gallery'), onTap: () {
            Navigator.pop(ctx);
            _pickPhoto(ImageSource.gallery);
          }),
          if (_photo != null || (widget.dog?.photoUrl != null && !_removePhoto))
            ListTile(leading: const Icon(Icons.delete_outline), title: const Text('Remove photo'), onTap: () {
              Navigator.pop(ctx);
              setState(() {
                _photo = null;
                _removePhoto = true;
              });
            }),
        ]),
      ),
    );
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 2, now.month, now.day),
      firstDate: DateTime(now.year - 30),
      lastDate: now,
      helpText: 'Date of birth (approximate is fine)',
    );
    if (d != null) setState(() => _dob = d);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    try {
      final dog = await context.read<Repository>().saveDog(
        id: widget.dog?.id,
        fields: {
          'name': _name.text.trim(),
          'breed': _breed.text.trim(),
          'sex': _sex,
          'is_neutered': _neutered?.toString(),
          'date_of_birth': _dob == null ? null : DateFormat('yyyy-MM-dd').format(_dob!),
          'weight_kg': _weight.text.trim(),
          'coat_color': _color.text.trim(),
          'notes': _notes.text.trim(),
        },
        photo: _photo,
        removePhoto: _removePhoto,
      );
      if (!mounted) return;
      showSnack(context, _editing ? 'Saved' : '${dog.name} added');
      Navigator.pop(context, dog);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final existingPhoto = !_removePhoto ? widget.dog?.photoUrl : null;
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit ${widget.dog!.name}' : 'Add a dog')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            Center(
              child: GestureDetector(
                onTap: _photoOptions,
                child: Stack(children: [
                  ClipOval(
                    child: _photo != null
                        ? Image.file(_photo!, width: 110, height: 110, fit: BoxFit.cover)
                        : NetImage(existingPhoto, width: 110, height: 110),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: CircleAvatar(radius: 18, child: const Icon(Icons.camera_alt, size: 18)),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name *'),
              validator: (v) => V.required(v, 'Name'),
            ),
            const SizedBox(height: 16),
            TextFormField(controller: _breed, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Breed')),
            const SizedBox(height: 16),
            Text('Sex', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'male', label: Text('Male')),
                ButtonSegment(value: 'female', label: Text('Female')),
                ButtonSegment(value: 'unknown', label: Text('Unknown')),
              ],
              selected: {_sex},
              onSelectionChanged: (s) => setState(() => _sex = s.first),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Neutered / spayed'),
              value: _neutered ?? false,
              onChanged: (v) => setState(() => _neutered = v),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.cake_outlined),
              title: Text(_dob == null ? 'Date of birth' : DateFormat('d MMM yyyy').format(_dob!)),
              subtitle: const Text('Approximate is fine'),
              trailing: _dob == null ? const Icon(Icons.edit_calendar) : IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => _dob = null)),
              onTap: _pickDob,
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _weight,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Weight (kg)'),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null;
                    final w = double.tryParse(v.trim());
                    return (w == null || w <= 0 || w > 150) ? 'Invalid weight' : null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: TextFormField(controller: _color, decoration: const InputDecoration(labelText: 'Coat colour'))),
            ]),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Notes', hintText: 'Allergies, past treatments, food...', alignLabelWithHint: true),
            ),
            const SizedBox(height: 24),
            BusyButton(label: _editing ? 'Save changes' : 'Add dog', onPressed: _save),
          ]),
        ),
      ),
    );
  }
}
