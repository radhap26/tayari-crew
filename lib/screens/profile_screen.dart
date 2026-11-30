import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models.dart';
import '../services/app_data.dart';
import '../services/auth_service.dart';
import '../services/ml_service.dart';
import '../ui.dart';

class ProfileScreen extends StatefulWidget {
  final AppData data;
  final User user;
  const ProfileScreen({super.key, required this.data, required this.user});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _flightId;
  bool _busy = false;

  Future<void> _do(Future<void> Function() job, String done) async {
    setState(() => _busy = true);
    String msg = done;
    try {
      await job();
    } catch (e) {
      msg = 'Failed: $e';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Flight? _pick(List<Flight> ups) {
    for (final f in ups) {
      if (f.id == _flightId) return f;
    }
    return ups.isEmpty ? null : ups.first;
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final u = widget.user;
    final ups = d.upcoming.where((f) => f.status != 'cancelled').toList();
    final Flight? sel = _pick(ups);
    final name = (u.displayName != null && u.displayName!.isNotEmpty) ? u.displayName! : (u.email ?? 'Crew');

    return Scaffold(
      appBar: AppBar(title: const Text('Profile', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Card(
          child: ListTile(
            leading: CircleAvatar(
              radius: 24,
              backgroundImage: u.photoURL != null ? NetworkImage(u.photoURL!) : null,
              child: u.photoURL == null ? Text(name[0].toUpperCase()) : null,
            ),
            title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(u.email ?? ''),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Demo controls', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const Text('Simulates Operations Control / the prediction engine so you can show live updates.', style: TextStyle(fontSize: 12, color: kGrey)),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _busy ? null : () => _do(d.fs.seedDemo, 'Sample KQ schedule loaded'),
                icon: const Icon(Icons.cloud_upload),
                label: const Text('Load sample KQ schedule'),
              ),
              const SizedBox(height: 14),
              if (sel == null)
                const Text('Load the sample schedule to enable flight controls.')
              else ...[
                const Text('Choose a flight', style: TextStyle(fontWeight: FontWeight.w700)),
                DropdownButton<String>(
                  isExpanded: true,
                  value: sel.id,
                  items: ups.map((f) => DropdownMenuItem<String>(value: f.id, child: Text('${f.flightNo}  ${f.origin} → ${f.dest}  ${fTime.format(f.depTime)}'))).toList(),
                  onChanged: (v) => setState(() => _flightId = v),
                ),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  FilledButton.tonal(
                    onPressed: _busy
                        ? null
                        : () => _do(() => d.fs.applyPrediction(sel, 0.82, 62, ['Severe weather at origin (simulated)', 'Low visibility (simulated)'], 'demo-control', forceNotify: true),
                            'Delay prediction sent'),
                    child: const Text('Predict delay'),
                  ),
                  FilledButton.tonal(
                    onPressed: _busy ? null : () => _do(() => d.fs.applyPrediction(sel, 0.14, 0, ['No significant risk factors'], 'demo-control', forceNotify: true), 'On-time prediction sent'),
                    child: const Text('Predict on time'),
                  ),
                  FilledButton.tonal(
                    onPressed: _busy ? null : () => _do(() => d.fs.applyStatus(sel, 'delayed', 45), 'Delay confirmed'),
                    child: const Text('Confirm delay +45'),
                  ),
                  FilledButton.tonal(
                    onPressed: _busy ? null : () => _do(() => d.fs.applyStatus(sel, 'on_time', 0), 'On time confirmed'),
                    child: const Text('Confirm on time'),
                  ),
                ]),
              ],
              const SizedBox(height: 10),
              Text('ML server: ${MlService.enabled ? MlService.baseUrl : 'not configured'}', style: const TextStyle(fontSize: 12, color: kGrey)),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(onPressed: () => AuthService().signOut(), icon: const Icon(Icons.logout), label: const Text('Sign out')),
      ]),
    );
  }
}
