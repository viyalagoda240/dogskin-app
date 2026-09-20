import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/repository.dart';
import '../../models/dog.dart';
import '../../models/misc.dart';
import '../../widgets/common.dart';
import '../scans/new_scan_screen.dart';
import '../scans/scan_detail_screen.dart';
import 'dog_form_screen.dart';

class DogDetailScreen extends StatefulWidget {
  final int dogId;
  const DogDetailScreen({super.key, required this.dogId});
  @override
  State<DogDetailScreen> createState() => _DogDetailScreenState();
}

class _DogDetailScreenState extends State<DogDetailScreen> {
  late Future<(Dog, List<TimelineRecord>)> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<Repository>().timeline(widget.dogId);
  }

  void _reload() => setState(() { _future = context.read<Repository>().timeline(widget.dogId); });

  Future<void> _delete(Dog dog) async {
    bool withHistory = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text('Delete ${dog.name}?'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('The profile will be removed from your list.'),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: withHistory,
              onChanged: (v) => setD(() => withHistory = v ?? false),
              title: const Text('Also delete all scans and vet reports'),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<Repository>().deleteDog(dog.id, deleteHistory: withHistory);
      if (!mounted) return;
      showSnack(context, '${dog.name} deleted');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) showError(context, e);
    }
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(Dog, List<TimelineRecord>)>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return Scaffold(appBar: AppBar(), body: const LoadingView());
        if (snap.hasError) return Scaffold(appBar: AppBar(), body: ErrorView(error: snap.error!, onRetry: _reload));
        final (dog, records) = snap.data!;
        final t = Theme.of(context);
        return Scaffold(
          appBar: AppBar(
            title: Text(dog.name),
            actions: [
              IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined), onPressed: () => _open(DogFormScreen(dog: dog))),
              IconButton(tooltip: 'Delete', icon: const Icon(Icons.delete_outline), onPressed: () => _delete(dog)),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _open(NewScanScreen(dogs: [dog], preselectedDogId: dog.id)),
            icon: const Icon(Icons.camera_alt),
            label: Text('Scan ${dog.name}'),
          ),
          body: RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(padding: const EdgeInsets.only(bottom: 96), children: [
              const SizedBox(height: 16),
              Center(child: DogAvatar(dog.photoUrl, size: 110)),
              const SizedBox(height: 12),
              Center(child: Text(dog.name, style: t.textTheme.headlineSmall)),
              if (dog.subtitle.isNotEmpty) Center(child: Text(dog.subtitle, style: t.textTheme.bodyMedium)),
              const SizedBox(height: 8),
              Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
                if (dog.weightKg != null) Chip(label: Text('${dog.weightKg} kg')),
                if (dog.coatColor != null && dog.coatColor!.isNotEmpty) Chip(label: Text(dog.coatColor!)),
                if (dog.isNeutered == true) const Chip(label: Text('Neutered')),
              ]),
              if (dog.notes != null && dog.notes!.isNotEmpty)
                Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: Text(dog.notes!, style: t.textTheme.bodyMedium)),
              const SectionTitle('Affected area over time'),
              _ProgressChart(records: records),
              SectionTitle('Health record (${records.length})'),
              if (records.isEmpty)
                const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('No scans yet.'))
              else
                for (final r in records.reversed)
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                    child: ListTile(
                      leading: ClipRRect(borderRadius: BorderRadius.circular(8), child: NetImage(r.thumbnailUrl, width: 52, height: 52)),
                      title: Text(r.disease ?? '-', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text([
                        fmtDateTime(r.createdAt),
                        if (r.affectedAreaPercent != null) '${r.affectedAreaPercent!.toStringAsFixed(0)}% affected',
                        if (r.severityLevel != null) prettyCode(r.severityLevel!),
                      ].join(' · ')),
                      trailing: StatusChip(r.status),
                      onTap: () => _open(ScanDetailScreen(scanId: r.scanId)),
                    ),
                  ),
            ]),
          ),
        );
      },
    );
  }
}

/// Line chart of affected area % (set by the vet, or the owner's estimate)
class _ProgressChart extends StatelessWidget {
  final List<TimelineRecord> records;
  const _ProgressChart({required this.records});

  @override
  Widget build(BuildContext context) {
    final points = records.where((r) => r.affectedAreaPercent != null && r.createdAt != null).toList();
    if (points.length < 2) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Text('The chart appears when at least two scans have an affected-area value (usually set by the vet).'),
      );
    }
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: 200,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 24, 0),
        child: LineChart(LineChartData(
          minY: 0,
          maxY: 100,
          gridData: const FlGridData(drawVerticalLine: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                interval: 25,
                getTitlesWidget: (v, meta) => Text('${v.toInt()}%', style: const TextStyle(fontSize: 11)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 28,
                getTitlesWidget: (v, meta) {
                  final i = v.toInt();
                  if (i < 0 || i >= points.length || v != i.toDouble()) return const SizedBox.shrink();
                  return Padding(padding: const EdgeInsets.only(top: 6), child: Text(fmtShort(points[i].createdAt), style: const TextStyle(fontSize: 10)));
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), points[i].affectedAreaPercent!)],
              isCurved: true,
              preventCurveOverShooting: true,
              color: cs.primary,
              barWidth: 3,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(show: true, color: cs.primary.withAlpha(40)),
            ),
          ],
        )),
      ),
    );
  }
}
