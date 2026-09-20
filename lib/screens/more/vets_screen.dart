import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/repository.dart';
import '../../models/misc.dart';
import '../../widgets/common.dart';

class VetsScreen extends StatefulWidget {
  const VetsScreen({super.key});
  @override
  State<VetsScreen> createState() => _VetsScreenState();
}

class _VetsScreenState extends State<VetsScreen> {
  late Future<List<VetContact>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<Repository>().vets();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Find a vet')),
      body: FutureBuilder<List<VetContact>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const LoadingView();
          if (snap.hasError) {
            return ErrorView(error: snap.error!, onRetry: () => setState(() { _future = context.read<Repository>().vets(); }));
          }
          final vets = snap.data!;
          if (vets.isEmpty) return const EmptyView(icon: Icons.local_hospital_outlined, title: 'No vets listed yet');
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: vets.length,
            itemBuilder: (_, i) {
              final v = vets[i];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(v.name, style: Theme.of(context).textTheme.titleMedium),
                    if (v.specialization != null) Text(v.specialization!, style: Theme.of(context).textTheme.bodySmall),
                    if (v.clinicName != null) ...[const SizedBox(height: 6), Text(v.clinicName!, style: const TextStyle(fontWeight: FontWeight.w600))],
                    if (v.clinicAddress != null) Text(v.clinicAddress!),
                    if (v.bio != null) ...[const SizedBox(height: 6), Text(v.bio!, maxLines: 3, overflow: TextOverflow.ellipsis)],
                    if (v.clinicPhone != null) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => launchUrl(Uri(scheme: 'tel', path: v.clinicPhone)),
                        icon: const Icon(Icons.call),
                        label: Text(v.clinicPhone!),
                      ),
                    ],
                  ]),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
