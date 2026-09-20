import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../core/repository.dart';
import '../../models/scan.dart';
import '../../widgets/common.dart';
import 'messages_screen.dart';

/// The full report of one scan.
class ScanDetailScreen extends StatefulWidget {
  final int scanId;
  final ScanDetail? initial; // pass it right after creating to avoid a reload
  const ScanDetailScreen({super.key, required this.scanId, this.initial});
  @override
  State<ScanDetailScreen> createState() => _ScanDetailScreenState();
}

class _ScanDetailScreenState extends State<ScanDetailScreen> {
  late Future<ScanDetail> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.initial != null ? Future.value(widget.initial!) : _load();
  }

  Future<ScanDetail> _load() => context.read<Repository>().scan(widget.scanId);
  void _reload() => setState(() { _future = _load(); });

  Future<void> _run(Future<ScanDetail> Function() action, String done) async {
    try {
      final s = await action();
      if (!mounted) return;
      setState(() { _future = Future.value(s); });
      showSnack(context, done);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _saveToDog(ScanDetail s) async {
    final repo = context.read<Repository>();
    try {
      final dogs = await repo.dogs();
      if (!mounted) return;
      if (dogs.isEmpty) return showSnack(context, 'Add a dog profile first (My dogs tab).');
      final dogId = await showModalBottomSheet<int>(
        context: context,
        builder: (ctx) => SafeArea(
          child: ListView(shrinkWrap: true, children: [
            const ListTile(title: Text('Save this scan to...', style: TextStyle(fontWeight: FontWeight.bold))),
            for (final d in dogs)
              ListTile(leading: DogAvatar(d.photoUrl, size: 40), title: Text(d.name), onTap: () => Navigator.pop(ctx, d.id)),
          ]),
        ),
      );
      if (dogId != null) await _run(() => repo.assignScanToDog(s.id, dogId), 'Saved to dog profile');
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _delete(ScanDetail s) async {
    if (!await confirmDialog(context, title: 'Delete this scan?', message: 'Photos and vet reports of this scan will be deleted.', confirm: 'Delete', danger: true)) return;
    if (!mounted) return;
    try {
      await context.read<Repository>().deleteScan(s.id);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _answerImageRequest(ScanDetail s, ImageRequest req) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Take photo'), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          ListTile(leading: const Icon(Icons.photo_library), title: const Text('Choose from gallery (up to 5)'), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
        ]),
      ),
    );
    if (source == null) return;
    final picker = ImagePicker();
    List<XFile> picked;
    if (source == ImageSource.camera) {
      final x = await picker.pickImage(source: source, maxWidth: 1600, imageQuality: 90);
      picked = x == null ? [] : [x];
    } else {
      picked = await picker.pickMultiImage(maxWidth: 1600, imageQuality: 90);
    }
    if (picked.isEmpty || !mounted) return;
    await _run(
      () => context.read<Repository>().uploadMoreImages(s.id, picked.take(5).map((x) => File(x.path)).toList(), imageRequestId: req.id),
      'Photos sent to the vet',
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ScanDetail>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return Scaffold(appBar: AppBar(), body: const LoadingView());
        if (snap.hasError) return Scaffold(appBar: AppBar(), body: ErrorView(error: snap.error!, onRetry: _reload));
        final s = snap.data!;
        return Scaffold(
          appBar: AppBar(
            title: Text(s.dogName ?? 'Quick scan'),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) {
                  switch (v) {
                    case 'dog':
                      _saveToDog(s);
                    case 'vet':
                      _run(() => context.read<Repository>().requestReview(s.id), 'Sent to the vets');
                    case 'delete':
                      _delete(s);
                  }
                },
                itemBuilder: (_) => [
                  if (s.dogId == null) const PopupMenuItem(value: 'dog', child: Text('Save to a dog profile')),
                  if (!s.vetReviewRequested || s.status == 'closed' && s.reviews.isEmpty)
                    const PopupMenuItem(value: 'vet', child: Text('Ask a vet to check')),
                  const PopupMenuItem(value: 'delete', child: Text('Delete scan')),
                ],
              ),
            ],
          ),
          floatingActionButton: s.vetReviewRequested
              ? FloatingActionButton.extended(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MessagesScreen(scanId: s.id))),
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Message vet'),
                )
              : null,
          body: RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(padding: const EdgeInsets.only(bottom: 96), children: [
              _Images(images: s.images),
              _Summary(scan: s),
              for (final req in s.openImageRequests) _ImageRequestCard(request: req, onUpload: () => _answerImageRequest(s, req)),
              if (s.reviews.isNotEmpty) ...[
                const SectionTitle('Vet opinion'),
                for (final r in s.reviews.reversed) _ReviewCard(review: r),
              ] else if (s.vetReviewRequested && s.status != 'closed')
                Card(
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: ListTile(
                    leading: const Icon(Icons.schedule),
                    title: Text(s.status == 'in_review' ? 'A vet is reviewing your scan' : 'Waiting for a vet'),
                    subtitle: const Text('You will get a notification when the vet replies. Follow the instructions below until then.'),
                  ),
                ),
              if (s.isZoonotic)
                Card(
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  color: Colors.red.withAlpha(25),
                  child: const ListTile(
                    leading: Icon(Icons.warning_amber, color: Colors.red),
                    title: Text('Can spread to people'),
                    subtitle: Text('Wash your hands after touching your dog and keep children away from the area until a vet advises.'),
                  ),
                ),
              SectionTitle('Instructions', trailing: s.isVetChecked ? null : const Tooltip(message: 'Medicine advice appears after a vet confirms', child: Icon(Icons.info_outline, size: 20))),
              if (s.instructions.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('No instructions for this result.'))
              else
                for (final i in s.instructions) _InstructionCard(instruction: i),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 20, 16, 0),
                child: Text('DogSkin gives an AI-based estimate and general care advice. It does not replace an examination by a veterinarian. '
                    'If your dog is in pain, bleeding, not eating or getting worse, visit a vet.',
                    style: TextStyle(fontSize: 12)),
              ),
            ]),
          ),
        );
      },
    );
  }
}

class _Images extends StatelessWidget {
  final List<ScanImage> images;
  const _Images({required this.images});
  @override
  Widget build(BuildContext context) {
    if (images.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 260,
      child: PageView(children: [
        for (final img in images)
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _FullImage(url: img.url))),
            child: NetImage(img.url, fit: BoxFit.cover),
          ),
      ]),
    );
  }
}

class _FullImage extends StatelessWidget {
  final String url;
  const _FullImage({required this.url});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
        body: Center(child: InteractiveViewer(child: Image.network(ApiClient.fileUrl(url)!))),
      );
}

class _Summary extends StatelessWidget {
  final ScanDetail scan;
  const _Summary({required this.scan});
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = scan;
    final corrected = s.finalCode != null && s.finalCode != s.predictedCode;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [StatusChip(s.status), const Spacer(), Text(fmtDateTime(s.createdAt), style: t.textTheme.bodySmall)]),
        const SizedBox(height: 10),
        Text(s.displayDisease, style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        if (corrected)
          Text('The app first said: ${s.predictedDisease}', style: t.textTheme.bodyMedium?.copyWith(decoration: TextDecoration.lineThrough)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, children: [
          if (s.confidence != null) Chip(avatar: const Icon(Icons.psychology_outlined, size: 18), label: Text('AI ${fmtPercent(s.confidence)} sure')),
          if (s.affectedAreaPercent != null)
            Chip(
              avatar: const Icon(Icons.blur_on, size: 18),
              label: Text('${s.affectedAreaPercent!.toStringAsFixed(0)}% affected${s.severitySource == 'vet' ? ' (vet)' : ''}'),
            ),
          if (s.severityLevel != null) Chip(label: Text(prettyCode(s.severityLevel!))),
          if (s.bodyArea != null) Chip(avatar: const Icon(Icons.place_outlined, size: 18), label: Text(s.bodyArea!)),
        ]),
        if (s.isUncertain && !s.isVetChecked)
          Card(
            margin: const EdgeInsets.only(top: 8),
            color: Colors.orange.withAlpha(25),
            child: const ListTile(
              leading: Icon(Icons.help_outline, color: Colors.orange),
              title: Text('The AI was not sure about this photo'),
              subtitle: Text('Treat this result with care until a vet has checked it.'),
            ),
          ),
        if (s.topPredictions.length > 1 && !s.isVetChecked) ...[
          const SizedBox(height: 8),
          Text('Other possibilities: ${s.topPredictions.skip(1).map((p) => '${prettyCode(p.code)} ${fmtPercent(p.p)}').join(', ')}',
              style: t.textTheme.bodySmall),
        ],
        if (s.ownerNotes != null && s.ownerNotes!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Your notes: ${s.ownerNotes}', style: t.textTheme.bodyMedium),
        ],
      ]),
    );
  }
}

class _ImageRequestCard extends StatelessWidget {
  final ImageRequest request;
  final VoidCallback onUpload;
  const _ImageRequestCard({required this.request, required this.onUpload});
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        color: Colors.red.withAlpha(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.add_a_photo, color: Colors.red),
              SizedBox(width: 8),
              Text('The vet needs more photos', style: TextStyle(fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 8),
            Text('"${request.message}"'),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: onUpload, icon: const Icon(Icons.upload), label: const Text('Upload photos')),
          ]),
        ),
      );
}

class _ReviewCard extends StatelessWidget {
  final VetReview review;
  const _ReviewCard({required this.review});

  static const _decisions = {
    'confirmed': ('Confirmed the result', Icons.verified, Colors.green),
    'corrected': ('Changed the result', Icons.edit_note, Colors.orange),
    'more_images_requested': ('Asked for more photos', Icons.add_a_photo, Colors.red),
    'visit_clinic': ('Recommends a clinic visit', Icons.local_hospital, Colors.red),
  };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final r = review;
    final (label, icon, color) = _decisions[r.decision] ?? (r.decision, Icons.info, Colors.grey);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold))),
            if (r.urgency != 'routine')
              Chip(
                label: Text(r.urgency == 'urgent' ? 'URGENT' : 'Soon'),
                backgroundColor: (r.urgency == 'urgent' ? Colors.red : Colors.orange).withAlpha(40),
                visualDensity: VisualDensity.compact,
              ),
          ]),
          if (r.correctedDisease != null) ...[
            const SizedBox(height: 6),
            Text('Vet\'s diagnosis: ${r.correctedDisease}', style: t.textTheme.titleSmall),
          ],
          const SizedBox(height: 8),
          Text(r.opinion),
          if (r.affectedAreaPercent != null || r.severityLevel != null) ...[
            const SizedBox(height: 8),
            Text([
              if (r.affectedAreaPercent != null) 'Affected area: ${r.affectedAreaPercent!.toStringAsFixed(0)}%',
              if (r.severityLevel != null) 'Severity: ${prettyCode(r.severityLevel!)}',
            ].join(' · '), style: t.textTheme.bodySmall),
          ],
          const Divider(height: 24),
          Row(children: [
            const CircleAvatar(radius: 16, child: Icon(Icons.medical_services_outlined, size: 18)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(r.vetName, style: const TextStyle(fontWeight: FontWeight.w600)),
                if (r.clinicName != null) Text(r.clinicName!, style: t.textTheme.bodySmall),
                Text(fmtDateTime(r.createdAt), style: t.textTheme.bodySmall),
              ]),
            ),
            if (r.clinicPhone != null)
              IconButton.filledTonal(
                tooltip: 'Call clinic',
                icon: const Icon(Icons.call),
                onPressed: () => launchUrl(Uri(scheme: 'tel', path: r.clinicPhone)),
              ),
          ]),
        ]),
      ),
    );
  }
}

class _InstructionCard extends StatelessWidget {
  final ScanInstruction instruction;
  const _InstructionCard({required this.instruction});
  @override
  Widget build(BuildContext context) {
    final i = instruction;
    final fromVet = i.source == 'vet';
    final t = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      color: fromVet ? t.colorScheme.primaryContainer : (i.isWithdrawn ? t.colorScheme.surfaceContainerHighest : null),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Opacity(
          opacity: i.isWithdrawn ? 0.55 : 1,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(fromVet ? Icons.medical_services : Icons.lightbulb_outline, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(i.title,
                    style: TextStyle(fontWeight: FontWeight.bold, decoration: i.isWithdrawn ? TextDecoration.lineThrough : null)),
              ),
            ]),
            const SizedBox(height: 6),
            Text(i.content, style: TextStyle(decoration: i.isWithdrawn ? TextDecoration.lineThrough : null)),
            if (i.isWithdrawn) ...[
              const SizedBox(height: 6),
              Text('The vet says this does not apply to your dog.', style: TextStyle(color: t.colorScheme.error, fontSize: 12)),
            ],
          ]),
        ),
      ),
    );
  }
}
