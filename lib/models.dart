import 'package:cloud_firestore/cloud_firestore.dart';

/// Delay-probability threshold at which crew are warned (same value as the ML service / Chapter 3).
const double kDelayThreshold = 0.65;

DateTime _ts(dynamic v, DateTime fallback) => v is Timestamp ? v.toDate() : fallback;

class Flight {
  final String id;
  final String flightNo;
  final String origin;
  final String dest;
  final DateTime depTime;
  final DateTime arrTime;
  final String aircraft;

  /// Confirmed operational status: scheduled | on_time | delayed | cancelled
  final String status;
  final int delayMinutes; // confirmed delay

  // ---- prediction fields ----
  final double predictedProb; // 0..1
  final int predictedDelayMin;
  final String predictionSource; // sample | ml-model | demo-control
  final List<String> reasons;
  final DateTime? predictionUpdatedAt;

  const Flight({
    required this.id,
    required this.flightNo,
    required this.origin,
    required this.dest,
    required this.depTime,
    required this.arrTime,
    required this.aircraft,
    required this.status,
    required this.delayMinutes,
    required this.predictedProb,
    required this.predictedDelayMin,
    required this.predictionSource,
    required this.reasons,
    required this.predictionUpdatedAt,
  });

  factory Flight.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? <String, dynamic>{};
    final dep = _ts(m['depTime'], DateTime.now());
    return Flight(
      id: d.id,
      flightNo: (m['flightNo'] ?? '') as String,
      origin: (m['origin'] ?? '') as String,
      dest: (m['dest'] ?? '') as String,
      depTime: dep,
      arrTime: _ts(m['arrTime'], dep.add(const Duration(hours: 2))),
      aircraft: (m['aircraft'] ?? '') as String,
      status: (m['status'] ?? 'scheduled') as String,
      delayMinutes: ((m['delayMinutes'] ?? 0) as num).toInt(),
      predictedProb: ((m['predictedProb'] ?? 0) as num).toDouble(),
      predictedDelayMin: ((m['predictedDelayMin'] ?? 0) as num).toInt(),
      predictionSource: (m['predictionSource'] ?? 'sample') as String,
      reasons: List<String>.from((m['reasons'] ?? const <String>[]) as List),
      predictionUpdatedAt: m['predictionUpdatedAt'] is Timestamp ? (m['predictionUpdatedAt'] as Timestamp).toDate() : null,
    );
  }

  bool get predictedDelay => status == 'scheduled' && predictedProb >= kDelayThreshold;

  /// Best estimate of the actual departure time.
  DateTime get estDeparture {
    if (status == 'delayed') return depTime.add(Duration(minutes: delayMinutes));
    if (predictedDelay) return depTime.add(Duration(minutes: predictedDelayMin));
    return depTime;
  }
}

class ScheduleUpdate {
  final String id;
  final String title;
  final String body;
  final String kind; // retime | crew | rotation | gate | info
  final DateTime createdAt;
  const ScheduleUpdate({required this.id, required this.title, required this.body, required this.kind, required this.createdAt});

  factory ScheduleUpdate.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? <String, dynamic>{};
    return ScheduleUpdate(
      id: d.id,
      title: (m['title'] ?? '') as String,
      body: (m['body'] ?? '') as String,
      kind: (m['kind'] ?? 'info') as String,
      createdAt: _ts(m['createdAt'], DateTime.now()),
    );
  }
}

class AppNotification {
  final String id;
  final String type; // predicted_delay | predicted_ontime | confirmed_delay | confirmed_ontime
  final String title;
  final String body;
  final String flightId;
  final DateTime createdAt;
  const AppNotification({required this.id, required this.type, required this.title, required this.body, required this.flightId, required this.createdAt});

  factory AppNotification.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? <String, dynamic>{};
    return AppNotification(
      id: d.id,
      type: (m['type'] ?? '') as String,
      title: (m['title'] ?? '') as String,
      body: (m['body'] ?? '') as String,
      flightId: (m['flightId'] ?? '') as String,
      createdAt: _ts(m['createdAt'], DateTime.now()),
    );
  }
}
