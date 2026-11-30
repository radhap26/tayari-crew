import 'package:flutter/material.dart';
import '../services/app_data.dart';
import '../ui.dart';
import '../widgets/flight_widgets.dart';

class ScheduleScreen extends StatefulWidget {
  final AppData data;
  const ScheduleScreen({super.key, required this.data});
  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  int seg = 0;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    Widget body;
    if (seg == 0) {
      final list = d.upcoming;
      body = list.isEmpty
          ? const Center(child: Text('No upcoming flights'))
          : ListView(padding: const EdgeInsets.all(14), children: list.map((f) => FlightCard(f)).toList());
    } else if (seg == 1) {
      final list = d.updates;
      body = list.isEmpty
          ? const Center(child: Text('No schedule updates yet'))
          : ListView(
              padding: const EdgeInsets.all(14),
              children: list
                  .map((u) => Card(
                        child: ListTile(
                          leading: CircleAvatar(backgroundColor: kBlue.withAlpha(30), child: Icon(updateIcon(u.kind), color: kBlue)),
                          title: Text(u.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${u.body}\n${timeAgo(u.createdAt)}'),
                          isThreeLine: true,
                        ),
                      ))
                  .toList(),
            );
    } else {
      final list = d.previous;
      body = list.isEmpty
          ? const Center(child: Text('No previous flights'))
          : ListView(padding: const EdgeInsets.all(14), children: list.map((f) => FlightCard(f)).toList());
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Schedule', style: TextStyle(fontWeight: FontWeight.w800))),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment<int>(value: 0, label: Text('Upcoming'), icon: Icon(Icons.flight_takeoff)),
                ButtonSegment<int>(value: 1, label: Text('New updates'), icon: Icon(Icons.fiber_new)),
                ButtonSegment<int>(value: 2, label: Text('Previous'), icon: Icon(Icons.history)),
              ],
              selected: {seg},
              onSelectionChanged: (s) => setState(() => seg = s.first),
            ),
          ),
        ),
        Expanded(child: body),
      ]),
    );
  }
}
