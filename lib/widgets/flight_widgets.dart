import 'package:flutter/material.dart';
import '../models.dart';
import '../ui.dart';

class FlightCard extends StatelessWidget {
  final Flight flight;
  const FlightCard(this.flight, {super.key});

  @override
  Widget build(BuildContext context) {
    final f = flight;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showFlightDetail(context, f),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(f.flightNo, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const Spacer(),
              StatusChip(f),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Text(f.origin, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.flight, size: 18)),
              Text(f.dest, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 4),
            Text('${fDay.format(f.depTime)} · dep ${fTime.format(f.depTime)}'
                '${f.estDeparture != f.depTime ? '  →  est ${fTime.format(f.estDeparture)}' : ''}'),
          ]),
        ),
      ),
    );
  }
}

void showFlightDetail(BuildContext context, Flight f) {
  final theme = Theme.of(context);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Text('${f.flightNo}  ${f.origin} → ${f.dest}', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const Spacer(),
            StatusChip(f),
          ]),
          const SizedBox(height: 14),
          _row('Scheduled departure', fFull.format(f.depTime)),
          _row('Estimated departure', fFull.format(f.estDeparture)),
          _row('Scheduled arrival', fFull.format(f.arrTime)),
          _row('Aircraft', f.aircraft.isEmpty ? '-' : f.aircraft),
          const Divider(height: 28),
          Text('Delay prediction', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(children: [
            Text('${(f.predictedProb * 100).round()}%', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(width: 10),
            Expanded(
              child: LinearProgressIndicator(
                value: f.predictedProb.clamp(0.0, 1.0),
                minHeight: 10,
                borderRadius: BorderRadius.circular(6),
                color: f.predictedProb >= kDelayThreshold ? kAmber : kGreen,
              ),
            ),
          ]),
          const SizedBox(height: 4),
          Text('Alert threshold ${(kDelayThreshold * 100).round()}%'
              '${f.predictedProb >= kDelayThreshold ? ' · expected delay ~${f.predictedDelayMin} min' : ''}'),
          const SizedBox(height: 10),
          ...f.reasons.map((r) => Padding(padding: const EdgeInsets.only(bottom: 3), child: Text('• $r'))),
          const SizedBox(height: 10),
          Text('Source: ${sourceLabel(f.predictionSource)}'
              '${f.predictionUpdatedAt != null ? ' · ${timeAgo(f.predictionUpdatedAt!)}' : ''}',
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12)),
        ]),
      ),
    ),
  );
}

Widget _row(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(k),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
      ]),
    );
