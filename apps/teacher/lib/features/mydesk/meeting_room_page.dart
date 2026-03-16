import 'package:flutter/material.dart';
import 'package:shared/shared.dart';

class MeetingRoomPage extends StatefulWidget {
  final String meetingId;
  const MeetingRoomPage({super.key, required this.meetingId});

  @override
  State<MeetingRoomPage> createState() => _MeetingRoomPageState();
}

class _MeetingRoomPageState extends State<MeetingRoomPage> {
  bool _isMuted = false;
  bool _isVideoOff = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Main Video Feed (Host)
          Positioned.fill(
            child: Image.network(
              'https://picsum.photos/800/1200',
              fit: BoxFit.cover,
            ),
          ),
          
          // Gradient Overlay
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.black54, Colors.transparent, Colors.black54],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                const Spacer(),
                _buildParticipantsGrid(),
                const SizedBox(height: 20),
                _buildControlBar(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
             child: Row(
               children: [
                 const Icon(Icons.circle, color: Colors.red, size: 12),
                 const SizedBox(width: 8),
                 Text('LIVE • 45:12', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
               ],
             ),
          ),
          GlassContainer(
            padding: const EdgeInsets.all(8),
            borderRadius: BorderRadius.circular(12),
            child: Text('ID: ${widget.meetingId}', style: const TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }

  Widget _buildParticipantsGrid() {
    return SizedBox(
      height: 120,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: 5,
        separatorBuilder: (_,__) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          return Container(
            width: 100,
            decoration: BoxDecoration(
              color: Colors.grey[900],
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
              image: DecorationImage(
                image: NetworkImage('https://i.pravatar.cc/150?u=$index'),
                fit: BoxFit.cover,
              ),
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.vertical(bottom: Radius.circular(16))),
                child: Text('User $index', style: const TextStyle(color: Colors.white, fontSize: 10), textAlign: TextAlign.center),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildControlBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E).withOpacity(0.9),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildControlBtn(
            icon: _isMuted ? Icons.mic_off : Icons.mic,
            active: _isMuted,
            color: _isMuted ? Colors.white : Colors.white,
             bg: _isMuted ? Colors.redAccent : Colors.grey[800]!,
            onTap: () => setState(() => _isMuted = !_isMuted),
          ),
           _buildControlBtn(
            icon: _isVideoOff ? Icons.videocam_off : Icons.videocam,
            active: _isVideoOff,
            color: Colors.white,
            bg: _isVideoOff ? Colors.redAccent : Colors.grey[800]!,
            onTap: () => setState(() => _isVideoOff = !_isVideoOff),
          ),
           _buildControlBtn(
            icon: Icons.chat_bubble,
            active: false,
            color: Colors.white,
            bg: Colors.grey[800]!,
            onTap: (){},
          ),
          _buildControlBtn(
            icon: Icons.call_end,
            active: true,
            color: Colors.white,
            bg: Colors.red,
            onTap: () => Navigator.pop(context),
            size: 32,
          ),
        ],
      ),
    );
  }

  Widget _buildControlBtn({
    required IconData icon,
    required bool active,
    required Color color,
    required Color bg,
    required VoidCallback onTap,
    double size = 24,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(icon, color: color, size: size),
      ),
    );
  }
}
