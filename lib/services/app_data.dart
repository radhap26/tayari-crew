import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models.dart';
import 'firestore_service.dart';

/// Holds live Firestore data for the signed-in user. Screens listen to this one object.
class AppData extends ChangeNotifier {
  final FirestoreService fs = FirestoreService();
  final String uid;
  AppData(this.uid);

  List<Flight> flights = [];
  List<ScheduleUpdate> updates = [];
  List<AppNotification> notifications = [];
  DateTime? lastSeen;
  DateTime? prevSeen;
  bool flightsLoaded = false;
  String? error;

  /// Called when a notification arrives while the app is open (shows a banner).
  void Function(AppNotification n)? onNewNotification;

  final List<StreamSubscription<dynamic>> _subs = [];
  bool _notifLoaded = false;

  void start() {
    _subs.add(fs.flights().listen((v) {
      flights = v;
      flightsLoaded = true;
      notifyListeners();
    }, onError: _onError));
    _subs.add(fs.updates().listen((v) {
      updates = v;
      notifyListeners();
    }, onError: _onError));
    _subs.add(fs.notifications().listen((v) {
      final known = notifications.map((n) => n.id).toSet();
      if (_notifLoaded) {
        for (final n in v) {
          if (!known.contains(n.id)) onNewNotification?.call(n);
        }
      }
      _notifLoaded = true;
      notifications = v;
      notifyListeners();
    }, onError: _onError));
    _subs.add(fs.lastSeen(uid).listen((v) {
      if (v != null && (lastSeen == null || v.isAfter(lastSeen!))) {
        lastSeen = v;
        notifyListeners();
      }
    }, onError: _onError));
  }

  void _onError(Object e) {
    error = e.toString().contains('permission-denied')
        ? 'Firestore permission denied. Publish the rules from firestore.rules in the Firebase console.'
        : e.toString();
    notifyListeners();
  }

  // ---------------------------------------------------------- derived lists
  List<Flight> get upcoming {
    final now = DateTime.now();
    return flights.where((f) => !f.depTime.isBefore(now)).toList();
  }

  List<Flight> get previous {
    final now = DateTime.now();
    final list = flights.where((f) => f.depTime.isBefore(now)).toList();
    return list.reversed.toList();
  }

  int get countOnTime => upcoming.where((f) => f.status == 'on_time' || (f.status == 'scheduled' && !f.predictedDelay)).length;
  int get countDelayed => upcoming.where((f) => f.status == 'delayed').length;
  int get countAtRisk => upcoming.where((f) => f.predictedDelay).length;

  int get unread => notifications.where((n) => lastSeen == null || n.createdAt.isAfter(lastSeen!)).length;

  void markSeen() {
    prevSeen = lastSeen;
    lastSeen = DateTime.now();
    fs.setLastSeen(uid, lastSeen!);
    notifyListeners();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}
