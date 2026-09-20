import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/repository.dart';
import '../../models/dog.dart';
import '../../widgets/common.dart';
import 'dog_detail_screen.dart';
import 'dog_form_screen.dart';

class DogListScreen extends StatefulWidget {
  const DogListScreen({super.key});
  @override
  State<DogListScreen> createState() => DogListScreenState();
}

class DogListScreenState extends State<DogListScreen> {
  late Future<List<Dog>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<Repository>().dogs();
  }

  void reload() => setState(() { _future = context.read<Repository>().dogs(); });

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My dogs')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(const DogFormScreen()),
        icon: const Icon(Icons.add),
        label: const Text('Add dog'),
      ),
      body: FutureBuilder<List<Dog>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const LoadingView();
          if (snap.hasError) return ErrorView(error: snap.error!, onRetry: reload);
          final dogs = snap.data!;
          if (dogs.isEmpty) {
            return EmptyView(
              icon: Icons.pets,
              title: 'No dogs yet',
              message: 'Create a profile for each dog to keep its skin health record.',
              action: FilledButton.icon(onPressed: () => _open(const DogFormScreen()), icon: const Icon(Icons.add), label: const Text('Add a dog')),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => reload(),
            child: ListView.builder(
              padding: const EdgeInsets.only(top: 8, bottom: 96),
              itemCount: dogs.length,
              itemBuilder: (_, i) {
                final d = dogs[i];
                final last = d.lastScanAt == null
                    ? 'No scans yet'
                    : 'Last: ${d.lastDisease ?? '-'} · ${fmtDate(d.lastScanAt)}';
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    leading: DogAvatar(d.photoUrl, size: 56),
                    title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text([if (d.subtitle.isNotEmpty) d.subtitle, last].join('\n')),
                    isThreeLine: d.subtitle.isNotEmpty,
                    trailing: d.lastScanStatus != null ? StatusChip(d.lastScanStatus!) : const Icon(Icons.chevron_right),
                    onTap: () => _open(DogDetailScreen(dogId: d.id)),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
