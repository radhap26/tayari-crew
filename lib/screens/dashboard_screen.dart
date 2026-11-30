import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models.dart';
import '../services/app_data.dart';
import '../ui.dart';
import '../widgets/flight_widgets.dart';

class DashboardScreen extends StatelessWidget {
  final AppData data;
  final User user;
  final VoidCallback onSeeAll;
  const DashboardScreen({super.key, required this.data, required this.user, required this.onSeeAll});

  String get _firstName {
    final n = user.displayName;
    if (n != null && n.trim().isNotEmpty) return n.trim().split(' ').first;
    return (user.email ?? 'Crew').split('@').first;
  }

  Widget _stat(BuildContext context, String label, int value, Color color, IconData icon) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          child: Column(children: [
            Icon(icon, color: color),
            const SizedBox(height: 4),
            Text('$value', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: color)),
            Text(label, style: const TextStyle(fontSize: 12)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ups = data.upcoming;
    final next = ups.where((f) => f.status != 'cancelled').isEmpty ? null : ups.where((f) => f.status != 'cancelled').first;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [Icon(Icons.flight_takeoff), SizedBox(width: 8), Text('Tayari Crew', style: TextStyle(fontWeight: FontWeight.w800))]),
      ),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Row(children: [
          CircleAvatar(
            radius: 24,
            backgroundImage: user.photoURL != null ? NetworkImage(user.photoURL!) : null,
            child: user.photoURL == null ? Text(_firstName.isEmpty ? '?' : _firstName[0].toUpperCase()) : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Jambo, $_firstName', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              Text('Here is your flight picture', style: TextStyle(color: cs.onSurfaceVariant)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        if (data.error != null)
          Card(color: cs.errorContainer, child: Padding(padding: const EdgeInsets.all(12), child: Text(data.error!))),
        if (!data.flightsLoaded)
          const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
        else if (data.flights.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                const Icon(Icons.event_busy, size: 40),
                const SizedBox(height: 8),
                const Text('No schedule loaded yet', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 4),
                const Text('Load the sample KQ schedule to start (Profile tab → Load sample KQ schedule), or tap below.', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(onPressed: () => data.fs.seedDemo(), child: const Text('Load sample KQ schedule')),
              ]),
            ),
          )
        else ...[
          Row(children: [
            _stat(context, 'On time', data.countOnTime, kGreen, Icons.check_circle),
            _stat(context, 'Delay risk', data.countAtRisk, kAmber, Icons.warning_amber_rounded),
            _stat(context, 'Delayed', data.countDelayed, kRed, Icons.schedule),
          ]),
          const SizedBox(height: 6),
          if (next != null)
            Card(
              color: cs.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Text('NEXT FLIGHT', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)),
                    const Spacer(),
                    StatusChip(next),
                  ]),
                  const SizedBox(height: 8),
                  Text('${next.flightNo}   ${next.origin} → ${next.dest}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('Scheduled ${fFull.format(next.depTime)}'),
                  if (next.estDeparture != next.depTime) Text('Estimated departure ${fTime.format(next.estDeparture)}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(onPressed: () => showFlightDetail(context, next), child: const Text('Details & prediction')),
                  ),
                ]),
              ),
            ),
          const SizedBox(height: 8),
          Row(children: [
            const Text('Upcoming flights', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const Spacer(),
            TextButton(onPressed: onSeeAll, child: const Text('See all')),
          ]),
          if (ups.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('No upcoming flights.')),
          ...ups.take(5).map((f) => FlightCard(f)),
        ],
      ]),
    );
  }
}
