import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/repository.dart';
import '../../models/scan.dart';
import '../../widgets/common.dart';
import '../../widgets/scan_tile.dart';
import 'scan_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => HistoryScreenState();
}

class HistoryScreenState extends State<HistoryScreen> {
  static const _filters = {
    'All': null,
    'Quick scans': 'quick',
    'Vet needs photos': 'more_images_requested',
    'Waiting for vet': 'pending_review',
    'Confirmed': 'confirmed',
    'Corrected': 'corrected',
  };
  String _filter = 'All';
  late Future<List<ScanSummary>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<ScanSummary>> _load() {
    final f = _filters[_filter];
    return context.read<Repository>().scans(
          quick: f == 'quick',
          status: f == 'quick' ? null : f,
          limit: 100,
        );
  }

  void reload() => setState(() { _future = _load(); });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan history')),
      body: Column(children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: [
              for (final name in _filters.keys)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(name),
                    selected: _filter == name,
                    onSelected: (_) {
                      _filter = name;
                      reload();
                    },
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<ScanSummary>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) return const LoadingView();
              if (snap.hasError) return ErrorView(error: snap.error!, onRetry: reload);
              final scans = snap.data!;
              if (scans.isEmpty) return const EmptyView(icon: Icons.history, title: 'No scans here yet');
              return RefreshIndicator(
                onRefresh: () async => reload(),
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: scans.length,
                  itemBuilder: (_, i) => ScanTile(
                    scan: scans[i],
                    onTap: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => ScanDetailScreen(scanId: scans[i].id)));
                      reload();
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}
