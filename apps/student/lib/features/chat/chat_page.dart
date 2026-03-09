import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class ChatPage extends StatelessWidget {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Mock Data
    final conversations = [
      {'name': 'Class Group (CS-A)', 'message': 'David: Assignment deadline?', 'time': '10:45 AM', 'count': 4, 'type': 'group', 'online': true},
      {'name': 'Dr. Sarah Wilson', 'message': 'Please meet me after class.', 'time': 'Yesterday', 'count': 1, 'type': 'faculty', 'online': false},
      {'name': 'Rahul Sharma', 'message': 'Sent the notes.', 'time': 'Yesterday', 'count': 0, 'type': 'student', 'online': true},
      {'name': 'Admin Office', 'message': 'Fee receipt approved.', 'time': 'Jan 24', 'count': 0, 'type': 'admin', 'online': false},
    ];

    return Scaffold(
      backgroundColor: Colors.transparent, // Shell handles background
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('COMMUNICATIONS', style: AppTheme.labelSmall.copyWith(color: AppTheme.neonCyan, letterSpacing: 2)),
                      Text('MESSAGES', style: AppTheme.displayLarge.copyWith(fontSize: 32)),
                    ],
                  ),
                  SpringButton(
                    onTap: () {
                      // Logic to create group would go here
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Create Group - Coming Soon')));
                    },
                    child: GlassContainer(
                      padding: const EdgeInsets.all(12),
                      borderRadius: BorderRadius.circular(16),
                      child: const Icon(Icons.group_add, color: AppTheme.neonGreen),
                    ),
                  ),
                ],
              ),
            ),
            
            // Online Status / Quick Contacts could go here nicely in a horizontal scroll
            
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                physics: const BouncingScrollPhysics(),
                itemCount: conversations.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final chat = conversations[index];
                  final isGroup = chat['type'] == 'group';
                  final isOnline = chat['online'] as bool;
                  
                  return SpringButton(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatDetailScreen(
                            name: chat['name'] as String,
                            isGroup: isGroup,
                          ),
                        ),
                      );
                    },
                    child: GlassContainer(
                      padding: const EdgeInsets.all(16),
                      borderRadius: BorderRadius.circular(24),
                      child: Row(
                        children: [
                          Stack(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: isGroup 
                                    ? const LinearGradient(colors: [Colors.purpleAccent, Colors.blueAccent])
                                    : null,
                                  color: isGroup ? null : Colors.white10,
                                  border: Border.all(color: Colors.white24),
                                  image: isGroup ? null : const DecorationImage(image: NetworkImage('https://i.pravatar.cc/150?img=33')),
                                ),
                                child: isGroup 
                                  ? const Icon(Icons.groups, color: Colors.white, size: 28)
                                  : (chat['type'] == 'admin' ? const Icon(Icons.admin_panel_settings, color: Colors.white) : null), // Fallback if no image
                              ),
                              if (isOnline)
                                Positioned(
                                  bottom: 2,
                                  right: 2,
                                  child: Container(
                                    width: 12, height: 12,
                                    decoration: BoxDecoration(
                                      color: AppTheme.neonGreen,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.black, width: 2),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      chat['name'] as String,
                                      style: AppTheme.titleLarge.copyWith(fontSize: 16),
                                    ),
                                    Text(
                                      chat['time'] as String,
                                      style: const TextStyle(color: Colors.white38, fontSize: 12),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        chat['message'] as String,
                                        style: TextStyle(
                                          color: (chat['count'] as int) > 0 ? Colors.white : Colors.white54,
                                          fontWeight: (chat['count'] as int) > 0 ? FontWeight.bold : FontWeight.normal,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if ((chat['count'] as int) > 0)
                                      Container(
                                        margin: const EdgeInsets.only(left: 8),
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppTheme.neonCyan,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          (chat['count'] as int).toString(),
                                          style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatDetailScreen extends StatefulWidget {
  final String name;
  final bool isGroup;

  const ChatDetailScreen({super.key, required this.name, required this.isGroup});

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [
    {'text': 'Hey, any update on the project?', 'isMe': false, 'time': '10:30 AM', 'status': 'read'},
    {'text': 'Yes, I finished the frontend part.', 'isMe': true, 'time': '10:32 AM', 'status': 'read'},
    {'text': 'What about the API integration?', 'isMe': false, 'time': '10:33 AM', 'status': 'read'},
  ];

  void _sendMessage() {
    if (_controller.text.trim().isEmpty) return;
    setState(() {
      _messages.add({
        'text': _controller.text.trim(),
        'isMe': true,
        'time': 'Now',
        'status': 'sent', // Initial status
      });
      _controller.clear();
    });
    
    // Simulate delivery/read
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() {
          _messages.last['status'] = 'delivered';
        });
      }
    });
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _messages.last['status'] = 'read';
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
                // Custom Chat Header
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      SpringButton(
                        onTap: () => Navigator.pop(context),
                        child: GlassContainer(
                          padding: const EdgeInsets.all(10),
                          borderRadius: BorderRadius.circular(12),
                          child: const Icon(Icons.arrow_back, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 16),
                      CircleAvatar(
                        backgroundColor: widget.isGroup ? Colors.purpleAccent : Colors.blueAccent,
                        child: Text(widget.name[0], style: const TextStyle(color: Colors.white)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                            Text(widget.isGroup ? 'Tap for Group Info' : 'Online', style: const TextStyle(color: AppTheme.neonGreen, fontSize: 12)),
                          ],
                        ),
                      ),
                      const Icon(Icons.more_vert, color: Colors.white54),
                    ],
                  ),
                ),

                // Chat Area
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      final isMe = msg['isMe'] as bool;
                      return Align(
                        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                          decoration: BoxDecoration(
                            color: isMe ? AppTheme.neonCyan.withOpacity(0.2) : Colors.white10,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft: isMe ? const Radius.circular(16) : Radius.zero,
                              bottomRight: isMe ? Radius.zero : const Radius.circular(16),
                            ),
                            border: Border.all(color: isMe ? AppTheme.neonCyan.withOpacity(0.3) : Colors.white10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(msg['text'] as String, style: const TextStyle(color: Colors.white, fontSize: 15)),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(msg['time'] as String, style: const TextStyle(color: Colors.white38, fontSize: 10)),
                                  if (isMe) ...[
                                    const SizedBox(width: 4),
                                    _buildStatusIcon(msg['status'] as String),
                                  ]
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Input Area
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: GlassContainer(
                          borderRadius: BorderRadius.circular(30),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: TextField(
                            controller: _controller,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              hintText: 'Type a message...',
                              hintStyle: TextStyle(color: Colors.white38),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SpringButton(
                        onTap: _sendMessage,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: const BoxDecoration(
                            color: AppTheme.neonCyan,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.send, color: Colors.black),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIcon(String status) {
    IconData icon;
    Color color;

    switch (status) {
      case 'sent':
        icon = Icons.check;
        color = Colors.white38;
        break;
      case 'delivered':
        icon = Icons.done_all;
        color = Colors.white38;
        break;
      case 'read':
        icon = Icons.done_all;
        color = AppTheme.neonCyan; // Neon Blue for read
        break;
      default:
        icon = Icons.access_time;
        color = Colors.white38;
    }

    return Icon(icon, size: 14, color: color);
  }
}
