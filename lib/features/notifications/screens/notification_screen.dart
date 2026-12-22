import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:gestparc/core/utils/format.dart';
import 'package:gestparc/features/notifications/providers/notification_provider.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      context.read<NotificationProvider>().loadNotifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    final notificationProvider = context.watch<NotificationProvider>();
    final notifications = notificationProvider.notifications;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Notifications',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (notifications.isNotEmpty)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'read-all') {
                  notificationProvider.markAllAsRead();
                } else if (value == 'delete-read') {
                  notificationProvider.deleteAllRead();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'read-all',
                  child: Text('Tout marquer lu'),
                ),
                const PopupMenuItem(
                  value: 'delete-read',
                  child: Text('Supprimer les lues'),
                ),
              ],
              icon: const Icon(Icons.more_vert, color: Colors.black87),
            ),
        ],
      ),
      body: notificationProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : notifications.isEmpty
              ? _buildEmptyState()
              : ListView.separated(
                  itemCount: notifications.length,
                  separatorBuilder: (context, index) => const Divider(height: 1, indent: 72),
                  itemBuilder: (context, index) {
                    final notification = notifications[index];
                    final isRead = notification['read'] == true;
                    
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _getIconColor(notification['type']).withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _getIcon(notification['type']),
                          color: _getIconColor(notification['type']),
                          size: 24,
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              notification['title'] ?? 'Notification',
                              style: TextStyle(
                                fontWeight: isRead ? FontWeight.w500 : FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          if (!isRead)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF4F46E5),
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            notification['message'] ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isRead ? Colors.black54 : Colors.black87,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            dateCourte(notification['created_at']),
                            style: const TextStyle(color: Colors.black38, fontSize: 12),
                          ),
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.black38, size: 20),
                        onPressed: () => notificationProvider.deleteNotification(notification['id']),
                      ),
                      onTap: () {
                        if (!isRead) {
                          notificationProvider.markAsRead(notification['id']);
                        }
                        // Le serveur envoie le chemin de l'écran concerné (ex. /parent/enfant/3/bulletins)
                        final lien = notification['link'];
                        if (lien is String && lien.startsWith('/') && !lien.startsWith('//')) {
                          context.push(lien);
                        }
                      },
                    );
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_none_rounded, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text(
            'Aucune notification',
            style: TextStyle(color: Colors.black38, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Vous serez alerté dès qu\'il y aura du nouveau.',
            style: TextStyle(color: Colors.black38, fontSize: 14),
          ),
        ],
      ),
    );
  }

  IconData _getIcon(String? type) {
    switch (type) {
      case 'note': return Icons.auto_graph_rounded;
      case 'absence': return Icons.person_off_rounded;
      case 'bulletin': return Icons.description_rounded;
      case 'info': return Icons.info_outline_rounded;
      default: return Icons.notifications_none_rounded;
    }
  }

  Color _getIconColor(String? type) {
    switch (type) {
      case 'note': return Colors.indigo;
      case 'absence': return Colors.orange;
      case 'bulletin': return Colors.blue;
      default: return Colors.grey;
    }
  }
}
