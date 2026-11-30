import 'package:flutter/material.dart';
import '../models.dart';
import '../services/app_data.dart';
import '../services/ml_service.dart';
import '../ui.dart';
import '../widgets/flight_widgets.dart';

class PredictionsScreen extends StatefulWidget {
  final AppData data;
  const PredictionsScreen({super.key, required this.data});
  @override
  State<PredictionsScreen> createState() => _PredictionsScreenState();
}

class _PredictionsScreenState extends State<PredictionsScreen> {
  bool _busy = false;
  String? _msg;

  Future<void> _runMl() async {
    setState(() {
      _busy = true;
      _msg = null;
    });
    var ok = 0;
    try {
      for (final f in widget.data.upcoming) {
        if (f.status == 'cancelled') continue;
        final r = await MlService.predict(f);
        await widget.data.fs.applyPrediction(f, r.prob, r.delayMin, r.reasons, 'ml-model');
        ok++;
      }
      _msg = 'ML model updated $ok flight(s).';
    } catch (e) {
      _msg = 'Could not reach the ML server: $e';
    }
    if (!mounted) return;
    setState(() => _busy = false);
  }

  Widget _card(Flight f) {
    final risky = f.predictedProb >= kDelayThreshold;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showFlightDetail(context, f),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('${f.flightNo}  ${f.origin} → ${f.dest}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const Spacer(),
              Text('${(f.predictedProb * 100).round()}%',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: risky ? kAmber : kGreen)),
            ]),
            const SizedBox(height: 4),
            Text('${fDay.format(f.depTime)} · dep ${fTime.format(f.depTime)}'),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: f.predictedProb.clamp(0.0, 1.0),
              minHeight: 9,
              borderRadius: BorderRadius.circular(6),
              color: risky ? kAmber : kGreen,
            ),
            const SizedBox(height: 8),
            Text(risky ? 'Delay likely (~+${f.predictedDelayMin} min)' : 'On time expected',
                style: TextStyle(fontWeight: FontWeight.w700, color: risky ? kAmber : kGreen)),
            if (f.reasons.isNotEmpty) Text(f.reasons.first, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 4),
            Text('Source: ${sourceLabel(f.predictionSource)}', style: const TextStyle(fontSize: 11, color: kGrey)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.data.upcoming.where((f) => f.status != 'cancelled').toList();
    return Scaffold(
      appBar: AppBar(title: const Text('KQ flight predictions', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Card(
          color: Theme.of(context).colorScheme.secondaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Delay risk for upcoming flights. Crew are alerted when risk reaches ${(kDelayThreshold * 100).round()}%.'),
              const SizedBox(height: 10),
              if (MlService.enabled)
                FilledButton.icon(
                  onPressed: _busy ? null : _runMl,
                  icon: _busy
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.auto_graph),
                  label: const Text('Run ML model now'),
                )
              else
                const Text('ML server not connected: showing stored predictions. (Run the app with ML_URL to enable live model runs.)',
                    style: TextStyle(fontSize: 12)),
              if (_msg != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_msg!, style: const TextStyle(fontWeight: FontWeight.w600))),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        if (list.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('No upcoming flights to predict'))),
        ...list.map(_card),
      ]),
    );
  }
}
