import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/repository.dart';
import '../../widgets/common.dart';

/// Shows an admin-managed page (about, disclaimer, ...). Works without login.
class AboutScreen extends StatefulWidget {
  final String slug;
  const AboutScreen({super.key, required this.slug});
  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  late Future<Map<String, dynamic>?> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<Repository>().page(widget.slug);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _future,
      builder: (context, snap) {
        final title = snap.data?['title'] ?? (widget.slug == 'about' ? 'About' : 'Information');
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: switch (snap.connectionState) {
            ConnectionState.done when snap.hasError => ErrorView(
                error: snap.error!,
                onRetry: () => setState(() { _future = context.read<Repository>().page(widget.slug); }),
              ),
            ConnectionState.done => SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (widget.slug == 'about') ...[
                    Center(child: Icon(Icons.pets, size: 64, color: Theme.of(context).colorScheme.primary)),
                    const SizedBox(height: 16),
                  ],
                  SelectableText(snap.data?['content'] ?? '', style: Theme.of(context).textTheme.bodyLarge),
                ]),
              ),
            _ => const LoadingView(),
          },
        );
      },
    );
  }
}
