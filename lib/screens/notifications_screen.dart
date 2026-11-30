import 'package:flutter/material.dart';
import '../services/app_data.dart';
import '../ui.dart';

class NotificationsScreen extends StatelessWidget {
  final AppData data;
  const NotificationsScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final list = data.notifications;
    final seen = data.prevSeen;
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications', style: TextStyle(fontWeight: FontWeight.w800))),
      body: list.isEmpty
          ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No notifications yet. Predicted and confirmed on-time / delay alerts appear here.', textAlign: TextAlign.center)))
          : ListView(
              padding: const EdgeInsets.all(14),
              children: list.map((n) {
                final isNew = seen == null || n.createdAt.isAfter(seen);
                final c = notifColor(n.type);
                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: isNew ? c : Colors.transparent, width: 1.5),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: c.withAlpha(32), child: Icon(notifIcon(n.type), color: c)),
                    title: Text(n.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(notifLabel(n.type), style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: .5)),
                      Text(n.body),
                      Text(timeAgo(n.createdAt), style: const TextStyle(fontSize: 11, color: kGrey)),
                    ]),
                    isThreeLine: true,
                  ),
                );
              }).toList(),
            ),
    );
  }
}
