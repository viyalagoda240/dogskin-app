import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/config.dart';
import '../../core/formatters.dart';
import '../../core/repository.dart';
import '../../ml/classifier.dart';
import '../../models/dog.dart';
import '../../widgets/common.dart';
import 'scan_detail_screen.dart';

/// Take photo -> model runs on the phone -> add details -> upload for vet review.
class NewScanScreen extends StatefulWidget {
  final List<Dog> dogs;
  final int? preselectedDogId;
  const NewScanScreen({super.key, required this.dogs, this.preselectedDogId});
  @override
  State<NewScanScreen> createState() => _NewScanScreenState();
}

class _NewScanScreenState extends State<NewScanScreen> {
  static const _areas = ['Head', 'Ear', 'Face', 'Neck', 'Back', 'Belly', 'Chest', 'Leg', 'Paw', 'Tail'];

  late int? _dogId = widget.preselectedDogId;
  final List<File> _images = []; // first image is analysed by the model
  ClassificationResult? _result;
  String? _modelError;
  bool _analysing = false;
  String? _bodyArea;
  String? _severity;
  bool _askVet = true;
  final _notes = TextEditingController();

  double _threshold = AppConfig.defaultConfidenceThreshold;
  String? _modelVersion;

  @override
  void initState() {
    super.initState();
    _loadServerModel();
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  /// Use the server's threshold/version if its class list matches our labels.txt
  Future<void> _loadServerModel() async {
    try {
      final classifier = context.read<SkinClassifier>();
      final m = await context.read<Repository>().activeModel();
      await classifier.load();
      if (m == null || !mounted) return;
      final classes = List<String>.from(m['classes'] ?? const []);
      if (classes.join(',') == classifier.labels.join(',')) {
        setState(() {
          _modelVersion = m['version'];
          _threshold = asDouble(m['confidence_threshold']) ?? _threshold;
        });
      }
    } catch (_) {/* offline or model missing - handled when analysing */}
  }

  Future<void> _pick(ImageSource source, {bool extra = false}) async {
    final x = await ImagePicker().pickImage(source: source, maxWidth: 1600, imageQuality: 90);
    if (x == null) return;
    final file = File(x.path);
    if (extra) {
      setState(() => _images.add(file));
      return;
    }
    setState(() {
      if (_images.isEmpty) {
        _images.add(file);
      } else {
        _images[0] = file;
      }
      _result = null;
      _modelError = null;
      _analysing = true;
    });
    try {
      final r = await context.read<SkinClassifier>().classify(file);
      if (mounted) setState(() => _result = r);
    } catch (e) {
      if (mounted) setState(() => _modelError = e.toString());
    } finally {
      if (mounted) setState(() => _analysing = false);
    }
  }

  void _sourceSheet({bool extra = false}) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Take photo'), onTap: () {
            Navigator.pop(ctx);
            _pick(ImageSource.camera, extra: extra);
          }),
          ListTile(leading: const Icon(Icons.photo_library), title: const Text('Choose from gallery'), onTap: () {
            Navigator.pop(ctx);
            _pick(ImageSource.gallery, extra: extra);
          }),
        ]),
      ),
    );
  }

  Future<void> _save() async {
    final r = _result;
    if (r == null) return;
    try {
      final scan = await context.read<Repository>().createScan(
            images: _images,
            predictedCode: r.top.code,
            confidence: r.top.p,
            topPredictions: r.topK(3),
            dogId: _dogId,
            modelVersion: _modelVersion,
            bodyArea: _bodyArea,
            ownerNotes: _notes.text.trim(),
            severityLevel: _severity,
            vetReview: _askVet,
          );
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ScanDetailScreen(scanId: scan.id, initial: scan)));
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('New skin check')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          // ---------- 1. which dog
          Text('1. Which dog?', style: t.textTheme.titleMedium),
          const SizedBox(height: 8),
          DropdownButtonFormField<int?>(
            value: _dogId,
            decoration: const InputDecoration(prefixIcon: Icon(Icons.pets)),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Quick scan (no dog profile)')),
              for (final d in widget.dogs) DropdownMenuItem<int?>(value: d.id, child: Text(d.name)),
            ],
            onChanged: (v) => setState(() => _dogId = v),
          ),
          if (_dogId == null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('You can save a quick scan to a dog later.', style: t.textTheme.bodySmall),
            ),

          // ---------- 2. photo
          const SizedBox(height: 24),
          Text('2. Photo of the skin', style: t.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (_images.isEmpty) ...[
            const _PhotoTips(),
            const SizedBox(height: 12),
            BusyButton(label: 'Take or choose a photo', icon: Icons.add_a_photo, onPressed: () async => _sourceSheet()),
          ] else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(aspectRatio: 1, child: Image.file(_images.first, fit: BoxFit.cover)),
            ),
            const SizedBox(height: 4),
            Text('The model looks at the centre square of the photo.', style: t.textTheme.bodySmall, textAlign: TextAlign.center),
            TextButton.icon(onPressed: () => _sourceSheet(), icon: const Icon(Icons.refresh), label: const Text('Retake photo')),
          ],

          // ---------- result
          if (_analysing) const Padding(padding: EdgeInsets.all(24), child: Center(child: Column(children: [
            CircularProgressIndicator(), SizedBox(height: 8), Text('Analysing on your phone...'),
          ]))),
          if (_modelError != null) _ModelErrorCard(message: _modelError!),
          if (_result != null) ...[
            const SizedBox(height: 8),
            _ResultCard(result: _result!, threshold: _threshold),

            // ---------- 3. details
            const SizedBox(height: 24),
            Text('3. Details for the vet (optional)', style: t.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('Where is it?', style: t.textTheme.labelLarge),
            const SizedBox(height: 6),
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final a in _areas)
                ChoiceChip(label: Text(a), selected: _bodyArea == a, onSelected: (s) => setState(() => _bodyArea = s ? a : null)),
            ]),
            const SizedBox(height: 16),
            Text('How bad does it look to you?', style: t.textTheme.labelLarge),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              emptySelectionAllowed: true,
              segments: const [
                ButtonSegment(value: 'mild', label: Text('Mild')),
                ButtonSegment(value: 'moderate', label: Text('Moderate')),
                ButtonSegment(value: 'severe', label: Text('Severe')),
              ],
              selected: {if (_severity != null) _severity!},
              onSelectionChanged: (s) => setState(() => _severity = s.isEmpty ? null : s.first),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _notes,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes',
                hintText: 'How long has it been there? Itching? Licking? Any treatment so far?',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            Text('More photos (other angles help the vet)', style: t.textTheme.labelLarge),
            const SizedBox(height: 6),
            SizedBox(
              height: 76,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (var i = 1; i < _images.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Stack(children: [
                      ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(_images[i], width: 76, height: 76, fit: BoxFit.cover)),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: GestureDetector(
                          onTap: () => setState(() => _images.removeAt(i)),
                          child: const CircleAvatar(radius: 11, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 14, color: Colors.white)),
                        ),
                      ),
                    ]),
                  ),
                if (_images.length < 5)
                  InkWell(
                    onTap: () => _sourceSheet(extra: true),
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(border: Border.all(color: t.colorScheme.outline), borderRadius: BorderRadius.circular(8)),
                      child: const Icon(Icons.add_a_photo_outlined),
                    ),
                  ),
              ]),
            ),

            // ---------- 4. vet review
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _askVet,
              onChanged: (v) => setState(() => _askVet = v),
              title: const Text('Ask a vet to check this'),
              subtitle: const Text('A vet reviews the photos, confirms or corrects the result and may send new instructions.'),
            ),
            const SizedBox(height: 12),
            BusyButton(label: 'Save & see advice', icon: Icons.check, onPressed: _save),
          ],
        ]),
      ),
    );
  }
}

class _PhotoTips extends StatelessWidget {
  const _PhotoTips();
  @override
  Widget build(BuildContext context) {
    const tips = [
      'Get close - the affected skin should fill most of the photo',
      'Use daylight, no flash if possible',
      'Hold the phone steady so the photo is sharp',
      'Part the fur so the skin is visible',
    ];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final tip in tips)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.check_circle_outline, size: 18, color: Colors.green),
                const SizedBox(width: 8),
                Expanded(child: Text(tip)),
              ]),
            ),
        ]),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final ClassificationResult result;
  final double threshold;
  const _ResultCard({required this.result, required this.threshold});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final top = result.top;
    final uncertain = top.p < threshold;
    final healthy = top.code == 'healthy';
    return Card(
      margin: EdgeInsets.zero,
      color: uncertain ? Colors.orange.withAlpha(25) : t.colorScheme.primaryContainer.withAlpha(120),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('AI result', style: t.textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(uncertain ? 'Not sure — possibly ${prettyCode(top.code)}' : (healthy ? 'Looks healthy' : prettyCode(top.code)),
              style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          for (final p in result.topK(3)) ...[
            Row(children: [
              Expanded(child: Text(prettyCode(p.code))),
              Text(fmtPercent(p.p)),
            ]),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: p.p, minHeight: 6, borderRadius: BorderRadius.circular(4)),
            const SizedBox(height: 8),
          ],
          if (uncertain)
            const Text('The model is not confident about this photo. Try a closer, sharper photo in daylight, and ask a vet to check.'),
          const SizedBox(height: 4),
          Text('This is an AI estimate, not a diagnosis.', style: t.textTheme.bodySmall),
        ]),
      ),
    );
  }
}

class _ModelErrorCard extends StatelessWidget {
  final String message;
  const _ModelErrorCard({required this.message});
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(top: 12),
        color: Theme.of(context).colorScheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text('Could not analyse the photo.\n\n$message\n\n'
              'Developers: make sure assets/model/dog_skin_model.tflite and labels.txt exist.'),
        ),
      );
}
