import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../models.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ------------------------------------------------------------ streams
  Stream<List<Flight>> flights() =>
      _db.collection('flights').orderBy('depTime').snapshots().map((s) => s.docs.map(Flight.fromDoc).toList());

  Stream<List<ScheduleUpdate>> updates() => _db
      .collection('schedule_updates')
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots()
      .map((s) => s.docs.map(ScheduleUpdate.fromDoc).toList());

  Stream<List<AppNotification>> notifications() => _db
      .collection('notifications')
      .orderBy('createdAt', descending: true)
      .limit(60)
      .snapshots()
      .map((s) => s.docs.map(AppNotification.fromDoc).toList());

  Stream<DateTime?> lastSeen(String uid) => _db.collection('users').doc(uid).snapshots().map((d) {
        final v = d.data()?['lastSeenNotifications'];
        return v is Timestamp ? v.toDate() : null;
      });

  // ------------------------------------------------------------ user
  Future<void> upsertUser(User u) {
    final fallback = (u.email ?? 'Crew').split('@').first;
    return _db.collection('users').doc(u.uid).set({
      'name': (u.displayName != null && u.displayName!.isNotEmpty) ? u.displayName : fallback,
      'email': u.email,
      'photoUrl': u.photoURL,
      'lastLogin': Timestamp.now(),
    }, SetOptions(merge: true));
  }

  Future<void> setLastSeen(String uid, DateTime t) =>
      _db.collection('users').doc(uid).set({'lastSeenNotifications': Timestamp.fromDate(t)}, SetOptions(merge: true));

  // ------------------------------------------------------------ writes used by the app
  /// Store a delay prediction on the flight and (optionally) raise a notification.
  Future<void> applyPrediction(Flight f, double prob, int delayMin, List<String> reasons, String source,
      {bool forceNotify = false}) async {
    final nowDelay = prob >= kDelayThreshold;
    final wasDelay = f.predictedProb >= kDelayThreshold;
    final notify = forceNotify || nowDelay != wasDelay || (nowDelay && f.predictionSource != source);
    final batch = _db.batch();
    batch.update(_db.collection('flights').doc(f.id), {
      'predictedProb': prob,
      'predictedDelayMin': delayMin,
      'reasons': reasons,
      'predictionSource': source,
      'predictionUpdatedAt': Timestamp.now(),
    });
    if (notify) {
      final pct = (prob * 100).round();
      batch.set(_db.collection('notifications').doc(), {
        'type': nowDelay ? 'predicted_delay' : 'predicted_ontime',
        'title': nowDelay ? 'Delay predicted: ${f.flightNo}' : 'On-time predicted: ${f.flightNo}',
        'body': nowDelay
            ? '${f.origin} → ${f.dest} · $pct% delay risk (~+$delayMin min). ${reasons.isNotEmpty ? reasons.first : ''}'
            : '${f.origin} → ${f.dest} · only $pct% delay risk. Expect departure on schedule.',
        'flightId': f.id,
        'createdAt': Timestamp.now(),
      });
    }
    await batch.commit();
  }

  /// Operations Control confirms the real status of a flight (simulated from the Profile tab).
  Future<void> applyStatus(Flight f, String status, int delayMin) async {
    final fmt = DateFormat('HH:mm');
    final newDep = fmt.format(f.depTime.add(Duration(minutes: delayMin)));
    final batch = _db.batch();
    batch.update(_db.collection('flights').doc(f.id), {'status': status, 'delayMinutes': delayMin});
    batch.set(_db.collection('notifications').doc(), {
      'type': status == 'delayed' ? 'confirmed_delay' : 'confirmed_ontime',
      'title': status == 'delayed' ? 'Delay confirmed: ${f.flightNo}' : 'On time confirmed: ${f.flightNo}',
      'body': status == 'delayed'
          ? '${f.origin} → ${f.dest} · +$delayMin min. New departure $newDep.'
          : '${f.origin} → ${f.dest} · departing as scheduled at ${fmt.format(f.depTime)}.',
      'flightId': f.id,
      'createdAt': Timestamp.now(),
    });
    if (status == 'delayed') {
      batch.set(_db.collection('schedule_updates').doc(), {
        'title': '${f.flightNo} retimed',
        'body': 'Departure moved to $newDep (+$delayMin min). Crew report time adjusts accordingly.',
        'kind': 'retime',
        'createdAt': Timestamp.now(),
      });
    }
    await batch.commit();
  }

  // ------------------------------------------------------------ sample data (clearly labelled "Sample data" in the UI)
  Future<void> seedDemo() async {
    final n = DateTime.now();
    final base = DateTime(n.year, n.month, n.day, n.hour);
    Timestamp at(Duration d) => Timestamp.fromDate(base.add(d));
    final batch = _db.batch();

    void flight(String id, String no, String o, String d, Duration dep, int blockMin, String status, int delay, double p, int pm,
        List<String> reasons, String aircraft) {
      batch.set(_db.collection('flights').doc(id), {
        'flightNo': no,
        'origin': o,
        'dest': d,
        'depTime': at(dep),
        'arrTime': at(dep + Duration(minutes: blockMin)),
        'aircraft': aircraft,
        'status': status,
        'delayMinutes': delay,
        'predictedProb': p,
        'predictedDelayMin': pm,
        'predictionSource': 'sample',
        'reasons': reasons,
        'predictionUpdatedAt': Timestamp.now(),
      });
    }

    const calm = ['No significant weather or schedule risk factors'];
    // upcoming
    flight('f1', 'KQ202', 'NBO', 'MBA', const Duration(hours: 2), 65, 'scheduled', 0, 0.18, 0, calm, 'E190');
    flight('f2', 'KQ412', 'NBO', 'DXB', const Duration(hours: 5), 355, 'scheduled', 0, 0.72, 54,
        ['Strong winds at origin', 'Evening departure congestion'], 'B737-800');
    flight('f3', 'KQ100', 'NBO', 'LHR', const Duration(hours: 9), 520, 'on_time', 0, 0.22, 0, calm, 'B787-8');
    flight('f4', 'KQ310', 'NBO', 'JNB', const Duration(hours: 26), 245, 'scheduled', 0, 0.41, 0, ['Moderate crosswind forecast'], 'B737-800');
    flight('f5', 'KQ540', 'NBO', 'ADD', const Duration(hours: 30), 140, 'delayed', 40, 0.81, 61,
        ['Low visibility at origin', 'Late inbound aircraft'], 'B737-800');
    flight('f6', 'KQ604', 'NBO', 'EBB', const Duration(hours: 50), 75, 'scheduled', 0, 0.12, 0, calm, 'E190');
    flight('f7', 'KQ722', 'NBO', 'LOS', const Duration(hours: 74), 330, 'scheduled', 0, 0.55, 0, ['Rainy-season convective activity'], 'B787-8');
    // previous
    flight('p1', 'KQ202', 'NBO', 'MBA', const Duration(hours: -22), 65, 'on_time', 0, 0.2, 0, calm, 'E190');
    flight('p2', 'KQ412', 'NBO', 'DXB', const Duration(hours: -46), 355, 'delayed', 35, 0.7, 52, ['Evening departure congestion'], 'B737-800');
    flight('p3', 'KQ100', 'NBO', 'LHR', const Duration(hours: -70), 520, 'on_time', 0, 0.25, 0, calm, 'B787-8');
    flight('p4', 'KQ310', 'NBO', 'JNB', const Duration(hours: -94), 245, 'delayed', 70, 0.78, 58, ['Heavy precipitation at origin'], 'B737-800');
    flight('p5', 'KQ540', 'NBO', 'ADD', const Duration(hours: -118), 140, 'on_time', 0, 0.15, 0, calm, 'B737-800');

    void update(String id, String title, String body, String kind, Duration ago) {
      batch.set(_db.collection('schedule_updates').doc(id), {
        'title': title,
        'body': body,
        'kind': kind,
        'createdAt': Timestamp.fromDate(DateTime.now().subtract(ago)),
      });
    }

    update('u1', 'KQ412 retimed', 'Departure moved from 18:40 to 19:35 due to late inbound aircraft.', 'retime', const Duration(hours: 1));
    update('u2', 'Standby assigned to KQ100', 'A standby First Officer has been added to the NBO–LHR rotation.', 'crew', const Duration(hours: 4));
    update('u3', 'Revised rotation published', 'Your rotation for the coming week has been updated. Review the new pairings.', 'rotation', const Duration(hours: 9));
    update('u4', 'Gate change KQ202', 'Boarding now at Gate 12 (previously Gate 7).', 'gate', const Duration(hours: 20));

    void notif(String id, String type, String title, String body, String fid, Duration ago) {
      batch.set(_db.collection('notifications').doc(id), {
        'type': type,
        'title': title,
        'body': body,
        'flightId': fid,
        'createdAt': Timestamp.fromDate(DateTime.now().subtract(ago)),
      });
    }

    notif('n1', 'predicted_delay', 'Delay predicted: KQ412', 'NBO → DXB · 72% delay risk (~+54 min). Strong winds at origin', 'f2', const Duration(minutes: 40));
    notif('n2', 'confirmed_delay', 'Delay confirmed: KQ540', 'NBO → ADD · +40 min. New departure shown on schedule.', 'f5', const Duration(hours: 3));
    notif('n3', 'confirmed_ontime', 'On time confirmed: KQ100', 'NBO → LHR · departing as scheduled.', 'f3', const Duration(hours: 6));

    await batch.commit();
  }
}
