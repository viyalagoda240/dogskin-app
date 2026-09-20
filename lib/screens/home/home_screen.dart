import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/repository.dart';
import '../../models/dog.dart';
import '../../models/scan.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/scan_tile.dart';
import '../more/notifications_screen.dart';
import '../scans/new_scan_screen.dart';
import '../scans/scan_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final void Function(int tab) onOpenTab;
  const HomeScreen({super.key, required this.onOpenTab});
  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  late Future<_HomeData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_HomeData> _load() async {
    final repo = context.read<Repository>();
    final results = await Future.wait([repo.dogs(), repo.scans(limit: 10), repo.notifications(unreadOnly: true)]);
    return _HomeData(
      results[0] as List<Dog>,
      results[1] as List<ScanSummary>,
      (results[2] as (int, List)).$1,
    );
  }

  void reload() => setState(() { _future = _load(); });

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    reload();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return Scaffold(
      appBar: AppBar(
        title: Text('Hi ${user?.firstName ?? ''} 👋'),
        actions: [
          FutureBuilder<_HomeData>(
            future: _future,
            builder: (_, snap) {
              final unread = snap.data?.unread ?? 0;
              return IconButton(
                tooltip: 'Notifications',
                onPressed: () => _open(const NotificationsScreen()),
                icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_outlined)),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<_HomeData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const LoadingView();
          if (snap.hasError) return ErrorView(error: snap.error!, onRetry: reload);
          final d = snap.data!;
          final needAction = d.scans.where((s) => s.openImageRequests > 0 || s.status == 'more_images_requested').toList();
          return RefreshIndicator(
            onRefresh: () async => reload(),
            child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              _ScanCard(onTap: () => _open(NewScanScreen(dogs: d.dogs))),
              if (needAction.isNotEmpty) ...[
                const SectionTitle('Needs your attention'),
                for (final s in needAction) ScanTile(scan: s, onTap: () => _open(ScanDetailScreen(scanId: s.id))),
              ],
              SectionTitle('My dogs', trailing: TextButton(onPressed: () => widget.onOpenTab(1), child: const Text('See all'))),
              if (d.dogs.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text('Add a dog profile to keep a health record for each dog. You can also scan without a profile.'),
                )
              else
                SizedBox(
                  height: 110,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: d.dogs.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 16),
                    itemBuilder: (_, i) => InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _open(NewScanScreen(dogs: d.dogs, preselectedDogId: d.dogs[i].id)),
                      child: SizedBox(
                        width: 76,
                        child: Column(children: [
                          DogAvatar(d.dogs[i].photoUrl, size: 64),
                          const SizedBox(height: 6),
                          Text(d.dogs[i].name, maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text('Scan', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Theme.of(context).colorScheme.primary)),
                        ]),
                      ),
                    ),
                  ),
                ),
              SectionTitle('Recent scans', trailing: TextButton(onPressed: () => widget.onOpenTab(2), child: const Text('History'))),
              if (d.scans.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('No scans yet. Tap "Check skin now" to start.'))
              else
                for (final s in d.scans.take(5)) ScanTile(scan: s, onTap: () => _open(ScanDetailScreen(scanId: s.id))),
            ]),
          );
        },
      ),
    );
  }
}

class _HomeData {
  final List<Dog> dogs;
  final List<ScanSummary> scans;
  final int unread;
  _HomeData(this.dogs, this.scans, this.unread);
}

class _ScanCard extends StatelessWidget {
  final VoidCallback onTap;
  const _ScanCard({required this.onTap});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Material(
        color: cs.primary,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Check skin now', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: cs.onPrimary, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text('Take a close-up photo of the affected skin. A vet will check the result.',
                      style: TextStyle(color: cs.onPrimary.withAlpha(220))),
                ]),
              ),
              const SizedBox(width: 12),
              CircleAvatar(radius: 30, backgroundColor: cs.onPrimary, child: Icon(Icons.camera_alt, color: cs.primary, size: 30)),
            ]),
          ),
        ),
      ),
    );
  }
}
