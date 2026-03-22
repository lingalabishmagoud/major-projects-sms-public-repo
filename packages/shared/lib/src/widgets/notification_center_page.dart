import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

final notificationsProvider = FutureProvider.family<List<Map<String, dynamic>>, String>((ref, role) async {
  final user = await ref.watch(authServiceProvider).getCurrentUser();
  if (user == null) return [];
  // For admin, we use 'admin', teacher 'teacher', etc.
  return ref.read(notificationServiceProvider).fetchNotifications(user.$id, role);
});

class NotificationCenterPage extends ConsumerStatefulWidget {
  final String appName;
  final Color primaryColor;
  final String userRole; // "student", "teacher", "admin"

  const NotificationCenterPage({
    super.key,
    required this.appName,
    required this.primaryColor,
    required this.userRole,
  });

  @override
  ConsumerState<NotificationCenterPage> createState() => _NotificationCenterPageState();
}

class _NotificationCenterPageState extends ConsumerState<NotificationCenterPage> {
  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(notificationsProvider(widget.userRole));

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E17),
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: notificationsAsync.when(
        loading: () => Center(child: CircularProgressIndicator(color: widget.primaryColor)),
        error: (e, st) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.redAccent))),
        data: (notifications) {
          if (notifications.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.notifications_off_outlined, color: Colors.white24, size: 80),
                  Text('No new notifications', style: const TextStyle(color: Colors.white54, fontSize: 16)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notif = notifications[index];
              return _buildNotificationCard(notif);
            },
          );
        },
      ),
    );
  }

  Widget _buildNotificationCard(Map<String, dynamic> notif) {
    bool isRead = notif['is_read'] == true;
    String id = notif['id'] ?? '';
    String senderId = notif['sender_id'] ?? '';
    String senderName = notif['sender_name'] ?? 'System';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassContainer(
        padding: const EdgeInsets.all(16),
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: widget.primaryColor.withOpacity(0.2),
                  child: Icon(Icons.person, color: widget.primaryColor, size: 16),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    notif['title'] ?? 'Notification',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (!isRead)
                  Container(
                    width: 8, height: 8,
                    decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              notif['message'] ?? '',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'From: $senderName',
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
                Row(
                  children: [
                    if (!isRead)
                      TextButton(
                        onPressed: () async {
                          await ref.read(notificationServiceProvider).markAsRead(id);
                          ref.invalidate(notificationsProvider(widget.userRole));
                        },
                        child: Text('Mark Read', style: TextStyle(color: widget.primaryColor, fontSize: 12)),
                      ),
                    if (senderId.isNotEmpty && senderId != 'system')
                      TextButton.icon(
                        icon: const Icon(Icons.reply, size: 14),
                        label: const Text('Reply', style: TextStyle(fontSize: 12)),
                        style: TextButton.styleFrom(foregroundColor: Colors.white),
                        onPressed: () => _showReplyDialog(senderId, senderName, notif['title']),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showReplyDialog(String targetUserId, String targetUserName, String originalTitle) {
    final msgCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        title: Text('Reply to $targetUserName', style: const TextStyle(color: Colors.white)),
        content: TextField(
          controller: msgCtrl,
          style: const TextStyle(color: Colors.white),
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'Type your reply message here...',
            hintStyle: const TextStyle(color: Colors.white38),
            filled: true,
            fillColor: Colors.white10,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.white38)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: widget.primaryColor),
            onPressed: () async {
              final replyTxt = msgCtrl.text.trim();
              if (replyTxt.isEmpty) return;
              
              Navigator.pop(ctx);
              final user = await ref.read(authServiceProvider).getCurrentUser();
              if (user == null) return;

              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sending reply...')));

              await ref.read(notificationServiceProvider).sendNotification(
                userId: targetUserId,
                title: 'Re: $originalTitle',
                message: replyTxt,
                senderId: user.$id,
                senderName: user.name ?? 'Someone',
                type: 'reply',
              );

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reply sent!')));
              }
            },
            child: const Text('Send Reply', style: TextStyle(color: Colors.black)),
          ),
        ],
      ),
    );
  }
}
