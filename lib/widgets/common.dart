import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/api_exception.dart';

void showSnack(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    content: Text(message),
    backgroundColor: error ? Theme.of(context).colorScheme.error : null,
    behavior: SnackBarBehavior.floating,
  ));
}

void showError(BuildContext context, Object e) => showSnack(context, ApiException.from(e).friendly, error: true);

Future<bool> confirmDialog(BuildContext context,
    {required String title, required String message, String confirm = 'Yes', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return r ?? false;
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});
  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

class ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const ErrorView({super.key, required this.error, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.cloud_off, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(ApiException.from(error).friendly, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Try again')),
          ]),
        ),
      );
}

class EmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  const EmptyView({super.key, required this.icon, required this.title, this.message, this.action});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(message!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ]),
        ),
      );
}

/// Image from the API server ('/uploads/...') with placeholder + error icon.
class NetImage extends StatelessWidget {
  final String? path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final IconData placeholderIcon;
  const NetImage(this.path, {super.key, this.width, this.height, this.fit = BoxFit.cover, this.placeholderIcon = Icons.pets});

  @override
  Widget build(BuildContext context) {
    final url = ApiClient.fileUrl(path);
    final bg = Theme.of(context).colorScheme.surfaceContainerHighest;
    final placeholder = Container(width: width, height: height, color: bg, child: Icon(placeholderIcon, color: Theme.of(context).colorScheme.outline));
    if (url == null) return placeholder;
    return Image.network(url, width: width, height: height, fit: fit,
        errorBuilder: (_, __, ___) => placeholder,
        loadingBuilder: (c, child, p) => p == null ? child : Container(width: width, height: height, color: bg));
  }
}

class DogAvatar extends StatelessWidget {
  final String? photoUrl;
  final double size;
  const DogAvatar(this.photoUrl, {super.key, this.size = 48});
  @override
  Widget build(BuildContext context) =>
      ClipOval(child: NetImage(photoUrl, width: size, height: size));
}

/// Coloured chip for a scan status
class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  static const labels = {
    'pending_review': 'Waiting for vet',
    'in_review': 'Vet is reviewing',
    'confirmed': 'Confirmed by vet',
    'corrected': 'Corrected by vet',
    'more_images_requested': 'Vet needs photos',
    'closed': 'Closed',
  };

  static Color color(String status) => switch (status) {
        'confirmed' => Colors.green,
        'corrected' => Colors.orange,
        'more_images_requested' => Colors.red,
        'in_review' => Colors.blue,
        'pending_review' => Colors.blueGrey,
        _ => Colors.grey,
      };

  @override
  Widget build(BuildContext context) {
    final c = color(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.withAlpha(30), borderRadius: BorderRadius.circular(12), border: Border.all(color: c.withAlpha(120))),
      child: Text(labels[status] ?? status, style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
        child: Row(children: [
          Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Button that shows a spinner while [onPressed] runs.
class BusyButton extends StatefulWidget {
  final String label;
  final Future<void> Function()? onPressed;
  final IconData? icon;
  const BusyButton({super.key, required this.label, required this.onPressed, this.icon});
  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) {
    final child = _busy
        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
        : Row(mainAxisSize: MainAxisSize.min, children: [
            if (widget.icon != null) ...[Icon(widget.icon, size: 20), const SizedBox(width: 8)],
            Text(widget.label),
          ]);
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: FilledButton(
        onPressed: _busy || widget.onPressed == null
            ? null
            : () async {
                setState(() => _busy = true);
                try {
                  await widget.onPressed!();
                } finally {
                  if (mounted) setState(() => _busy = false);
                }
              },
        child: child,
      ),
    );
  }
}

/// Reusable form validators
class V {
  static String? required(String? v, [String name = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$name is required' : null;
  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email is required';
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim()) ? null : 'Enter a valid email';
  }

  static String? password(String? v) {
    if (v == null || v.length < 8) return 'At least 8 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(v)) return 'Add at least one letter';
    if (!RegExp(r'[0-9]').hasMatch(v)) return 'Add at least one number';
    return null;
  }

  static String? code(String? v) =>
      RegExp(r'^\d{6}$').hasMatch((v ?? '').trim()) ? null : 'Enter the 6-digit code';
}
