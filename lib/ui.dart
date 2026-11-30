import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'models.dart';

const Color kBlue = Color(0xFF0B5CAB);
const Color kNavy = Color(0xFF063B73);
const Color kGreen = Color(0xFF1E8E5A);
const Color kRed = Color(0xFFC0392B);
const Color kAmber = Color(0xFFD98E04);
const Color kGrey = Color(0xFF7F8C8D);

/// Lets any code show a banner (used for live notification pop-ups).
final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

final DateFormat fTime = DateFormat('HH:mm');
final DateFormat fDay = DateFormat('EEE d MMM');
final DateFormat fFull = DateFormat('EEE d MMM, HH:mm');

String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return '${d.inDays} d ago';
}

class StatusInfo {
  final String label;
  final Color color;
  final IconData icon;
  const StatusInfo(this.label, this.color, this.icon);
}

StatusInfo statusOf(Flight f) {
  switch (f.status) {
    case 'cancelled':
      return const StatusInfo('Cancelled', kGrey, Icons.block);
    case 'delayed':
      return StatusInfo('Delayed +${f.delayMinutes} min', kRed, Icons.schedule);
    case 'on_time':
      return const StatusInfo('On time', kGreen, Icons.check_circle);
    default:
      if (f.predictedProb >= kDelayThreshold) {
        return StatusInfo('Delay predicted ${(f.predictedProb * 100).round()}%', kAmber, Icons.warning_amber_rounded);
      }
      return const StatusInfo('Scheduled', kBlue, Icons.flight_takeoff);
  }
}

class StatusChip extends StatelessWidget {
  final Flight flight;
  const StatusChip(this.flight, {super.key});

  @override
  Widget build(BuildContext context) {
    final s = statusOf(flight);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: s.color.withAlpha(32), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(s.icon, size: 14, color: s.color),
        const SizedBox(width: 5),
        Text(s.label, style: TextStyle(color: s.color, fontWeight: FontWeight.w700, fontSize: 12)),
      ]),
    );
  }
}

String sourceLabel(String s) {
  switch (s) {
    case 'ml-model':
      return 'ML model (Random Forest)';
    case 'demo-control':
      return 'Demo control (simulated)';
    default:
      return 'Sample data';
  }
}

IconData notifIcon(String type) {
  switch (type) {
    case 'predicted_delay':
      return Icons.warning_amber_rounded;
    case 'predicted_ontime':
      return Icons.insights;
    case 'confirmed_delay':
      return Icons.schedule;
    case 'confirmed_ontime':
      return Icons.check_circle;
    default:
      return Icons.notifications;
  }
}

Color notifColor(String type) {
  switch (type) {
    case 'predicted_delay':
      return kAmber;
    case 'confirmed_delay':
      return kRed;
    case 'confirmed_ontime':
      return kGreen;
    default:
      return kBlue;
  }
}

String notifLabel(String type) {
  switch (type) {
    case 'predicted_delay':
      return 'PREDICTED DELAY';
    case 'predicted_ontime':
      return 'PREDICTED ON TIME';
    case 'confirmed_delay':
      return 'CONFIRMED DELAY';
    case 'confirmed_ontime':
      return 'CONFIRMED ON TIME';
    default:
      return 'NOTICE';
  }
}

IconData updateIcon(String kind) {
  switch (kind) {
    case 'retime':
      return Icons.update;
    case 'crew':
      return Icons.groups;
    case 'rotation':
      return Icons.event_repeat;
    case 'gate':
      return Icons.meeting_room;
    default:
      return Icons.info_outline;
  }
}
