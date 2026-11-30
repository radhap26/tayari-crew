import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models.dart';
import '../services/app_data.dart';
import '../ui.dart';
import 'dashboard_screen.dart';
import 'notifications_screen.dart';
import 'predictions_screen.dart';
import 'profile_screen.dart';
import 'schedule_screen.dart';

class HomeShell extends StatefulWidget {
  final User user;
  const HomeShell({super.key, required this.user});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final AppData data;
  int tab = 0;

  @override
  void initState() {
    super.initState();
    data = AppData(widget.user.uid);
    data.onNewNotification = _banner;
    data.start();
    data.fs.upsertUser(widget.user);
  }

  void _banner(AppNotification n) {
    final m = messengerKey.currentState;
    if (m == null) return;
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: notifColor(n.type),
      duration: const Duration(seconds: 6),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(n.title, style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
        Text(n.body, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white)),
      ]),
      action: SnackBarAction(
        label: 'VIEW',
        textColor: Colors.white,
        onPressed: () {
          setState(() => tab = 3);
          data.markSeen();
        },
      ),
    ));
  }

  @override
  void dispose() {
    data.dispose();
    super.dispose();
  }

  void _go(int i) {
    setState(() => tab = i);
    if (i == 3) data.markSeen();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: data,
      builder: (context, _) {
        return Scaffold(
          body: IndexedStack(index: tab, children: [
            DashboardScreen(data: data, user: widget.user, onSeeAll: () => _go(1)),
            ScheduleScreen(data: data),
            PredictionsScreen(data: data),
            NotificationsScreen(data: data),
            ProfileScreen(data: data, user: widget.user),
          ]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: _go,
            destinations: [
              const NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Home'),
              const NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Schedule'),
              const NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Predictions'),
              NavigationDestination(
                icon: Badge(isLabelVisible: data.unread > 0, label: Text('${data.unread}'), child: const Icon(Icons.notifications_outlined)),
                selectedIcon: const Icon(Icons.notifications),
                label: 'Alerts',
              ),
              const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
            ],
          ),
        );
      },
    );
  }
}
