import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../models/scan.dart';
import 'common.dart';

class ScanTile extends StatelessWidget {
  final ScanSummary scan;
  final VoidCallback onTap;
  final bool showDog;
  const ScanTile({super.key, required this.scan, required this.onTap, this.showDog = true});

  @override
  Widget build(BuildContext context) {
    final sub = [
      fmtDateTime(scan.createdAt),
      if (showDog) scan.dogName ?? 'Quick scan',
      if (scan.affectedAreaPercent != null) '${scan.affectedAreaPercent!.toStringAsFixed(0)}% affected',
    ].join(' · ');
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            ClipRRect(borderRadius: BorderRadius.circular(10), child: NetImage(scan.thumbnailUrl, width: 64, height: 64)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(scan.disease ?? 'Unknown', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(sub, style: Theme.of(context).textTheme.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
                Row(children: [
                  StatusChip(scan.status),
                  if (scan.isUncertain) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.help_outline, size: 16, color: Colors.orange),
                  ],
                ]),
              ]),
            ),
            const Icon(Icons.chevron_right),
          ]),
        ),
      ),
    );
  }
}
