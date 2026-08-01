import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/providers.dart';
import '../../../core/theme/theme.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsFutureProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Farm Alerts & Reminders'),
        actions: [
          IconButton(
            icon: const Icon(Icons.mark_chat_read),
            tooltip: 'Mark All Read',
            onPressed: () async {
              final notifs = notificationsAsync.value;
              if (notifs != null) {
                final repo = ref.read(notificationRepositoryProvider);
                for (var n in notifs) {
                  if (!n.read) {
                    await repo.markAsRead(n.id);
                  }
                }
                ref.refresh(notificationsFutureProvider);
                ref.refresh(dashboardFutureProvider);
                
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('All alerts marked as read.')),
                );
              }
            },
          ),
        ],
      ),
      body: notificationsAsync.when(
        data: (notifs) {
          if (notifs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none, size: 64, color: Colors.grey.withOpacity(0.5)),
                  const SizedBox(height: 16),
                  const Text('All quiet on your fields!', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('No critical anomalies or reminders logged.', style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.refresh(notificationsFutureProvider),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: notifs.length,
              itemBuilder: (context, index) {
                final notif = notifs[index];
                return _buildNotifCard(context, ref, notif);
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading alerts: $err')),
      ),
    );
  }

  Widget _buildNotifCard(BuildContext context, WidgetRef ref, NotificationModel notif) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Categorize by alert type
    IconData icon;
    Color color;

    switch (notif.type) {
      case 'disease':
        icon = Icons.bug_report;
        color = AppTheme.dangerRed;
        break;
      case 'weather':
        icon = Icons.thunderstorm_outlined;
        color = AppTheme.warningOrange;
        break;
      case 'irrigation':
        icon = Icons.water_drop;
        color = Colors.blue;
        break;
      default:
        icon = Icons.satellite_alt_outlined;
        color = AppTheme.primaryGreen;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: notif.read 
          ? (isDark ? const Color(0xFF1E293B).withOpacity(0.5) : Colors.white.withOpacity(0.7))
          : (isDark ? const Color(0xFF1E293B) : Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: notif.read 
              ? Colors.transparent 
              : color.withOpacity(0.4), 
          width: 1,
        ),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.15),
          child: Icon(icon, color: color),
        ),
        title: Text(
          notif.message,
          style: TextStyle(
            fontSize: 13,
            fontWeight: notif.read ? FontWeight.normal : FontWeight.bold,
            color: notif.read 
                ? (isDark ? Colors.white60 : Colors.black54)
                : (isDark ? Colors.white : Colors.black87),
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6.0),
          child: Text(
            _formatTimestamp(notif.createdAt),
            style: const TextStyle(fontSize: 10, color: Colors.grey),
          ),
        ),
        trailing: !notif.read
            ? IconButton(
                icon: const Icon(Icons.check_circle_outline, color: Colors.grey),
                tooltip: 'Mark read',
                onPressed: () async {
                  await ref.read(notificationRepositoryProvider).markAsRead(notif.id);
                  ref.refresh(notificationsFutureProvider);
                  ref.refresh(dashboardFutureProvider);
                },
              )
            : const Icon(Icons.check_circle, color: Colors.green, size: 18),
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 60) return '${diff.inMinutes} minutes ago';
    if (diff.inHours < 24) return '${diff.inHours} hours ago';
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
