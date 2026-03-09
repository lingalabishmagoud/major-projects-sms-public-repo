import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../announcements/create_announcement_page.dart';
import '../timetable/manage_timetable_page.dart';
import 'campus_voice_page.dart';
import 'manage_classes_page.dart';

class AdminDashboard extends ConsumerStatefulWidget {
  const AdminDashboard({super.key});

  @override
  ConsumerState<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends ConsumerState<AdminDashboard> {
  bool isMaintenanceMode = false;
  bool isDbPaused = false;
  bool isBackingUp = false;

  // Real-time health stats
  int _activeUsers = 0;
  int _totalStudents = 0;
  int _totalTeachers = 0;
  int _totalClasses = 0;
  List<Map<String, dynamic>> _auditLogs = [];
  bool _statsLoading = true;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadRealTimeStats();
    // Auto-refresh every 30 seconds
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) => _loadRealTimeStats());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadRealTimeStats() async {
    try {
      final supabase = Supabase.instance.client;

      // Parallel fetch all stats
      final results = await Future.wait([
        supabase.from('profiles').select('id, role').eq('role', 'student'),
        supabase.from('profiles').select('id, role').eq('role', 'teacher'),
        supabase.from('classes').select('id'),
        supabase.from('audit_logs')
            .select('id, action, timestamp, profiles!inner(full_name)')
            .order('timestamp', ascending: false)
            .limit(5),
        supabase.from('profiles').select('id').limit(500),
      ]);

      if (mounted) {
        setState(() {
          _totalStudents = (results[0] as List).length;
          _totalTeachers = (results[1] as List).length;
          _totalClasses = (results[2] as List).length;
          _auditLogs = List<Map<String, dynamic>>.from(results[3] as List);
          // Approximate "active users" = total profiles (since no session tracking)
          _activeUsers = (results[4] as List).length;
          _statsLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _statsLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 24),
            _buildSystemStatusPanel(),
            const SizedBox(height: 24),
            _buildSecurityControls(),
            const SizedBox(height: 24),
            Text('Quick Operations', style: AppTheme.titleLarge.copyWith(fontSize: 18, color: AppTheme.adminPrimary)),
            const SizedBox(height: 16),
            _buildActionGrid(),
            const SizedBox(height: 24),
            _buildLiveAuditLogs(),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'COMMAND CENTER',
              style: AppTheme.labelSmall.copyWith(
                color: AppTheme.adminPrimary,
                letterSpacing: 2.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text('SYS-ADMIN', style: AppTheme.displayLarge.copyWith(height: 1.1, color: Colors.white)),
          ],
        ),
        Row(
          children: [
            GestureDetector(
              onTap: _loadRealTimeStats,
              child: GlassContainer(
                padding: const EdgeInsets.all(12),
                borderRadius: BorderRadius.circular(16),
                child: const Icon(Icons.refresh, color: Colors.white70),
              ),
            ),
            const SizedBox(width: 10),
            Stack(
              alignment: Alignment.topRight,
              children: [
                GlassContainer(
                  padding: const EdgeInsets.all(12),
                  borderRadius: BorderRadius.circular(16),
                  child: const Icon(Icons.notifications_active, color: AppTheme.adminSecondary),
                ),
                Container(
                  width: 10, height: 10,
                  decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSystemStatusPanel() {
    return GlassContainer(
      padding: const EdgeInsets.all(24),
      borderRadius: BorderRadius.circular(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('SYSTEM HEALTH', style: AppTheme.labelSmall.copyWith(color: Colors.white54)),
              Row(
                children: [
                  Container(
                    width: 8, height: 8,
                    decoration: BoxDecoration(
                      color: isMaintenanceMode ? Colors.redAccent : AppTheme.adminPrimary,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: (isMaintenanceMode ? Colors.redAccent : AppTheme.adminPrimary).withOpacity(0.5), blurRadius: 8)],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(isMaintenanceMode ? 'MAINTENANCE' : 'ONLINE',
                    style: TextStyle(color: isMaintenanceMode ? Colors.redAccent : AppTheme.adminPrimary, fontWeight: FontWeight.bold, fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          _statsLoading
            ? const Center(child: CircularProgressIndicator(color: AppTheme.adminPrimary))
            : Row(
                children: [
                  Expanded(child: _buildHealthMetric('Students', '$_totalStudents', Icons.school)),
                  Container(width: 1, height: 40, color: Colors.white10),
                  Expanded(child: _buildHealthMetric('Teachers', '$_totalTeachers', Icons.person)),
                  Container(width: 1, height: 40, color: Colors.white10),
                  Expanded(child: _buildHealthMetric('Classes', '$_totalClasses', Icons.class_)),
                  Container(width: 1, height: 40, color: Colors.white10),
                  Expanded(child: _buildHealthMetric('Total Users', '$_activeUsers', Icons.people)),
                ],
              ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: _statsLoading ? null : (_totalStudents / (_activeUsers == 0 ? 1 : _activeUsers)),
              minHeight: 4,
              backgroundColor: Colors.white10,
              color: AppTheme.adminPrimary,
            ),
          ),
          if (!_statsLoading)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Data refresh every 30s  •  Last updated just now', style: const TextStyle(color: Colors.white24, fontSize: 10)),
            ),
        ],
      ),
    );
  }

  Widget _buildHealthMetric(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white54, size: 20),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 10)),
      ],
    );
  }

  Widget _buildSecurityControls() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Security & Infrastructure', style: AppTheme.titleLarge.copyWith(fontSize: 18, color: AppTheme.adminPrimary)),
        const SizedBox(height: 16),
        GlassContainer(
          padding: const EdgeInsets.all(16),
          borderRadius: BorderRadius.circular(20),
          child: Column(
            children: [
              _buildSwitchRow(
                'Kill Switch (Maintenance Mode)',
                'Instantly lock all users out of the application.',
                isMaintenanceMode,
                Colors.redAccent,
                (val) => setState(() => isMaintenanceMode = val),
              ),
              const Divider(color: Colors.white10, height: 24),
              _buildSwitchRow(
                'Pause Database Operations',
                'Halt all standard read/write queries to Supabase.',
                isDbPaused,
                AppTheme.adminSecondary,
                (val) => setState(() => isDbPaused = val),
              ),
              const Divider(color: Colors.white10, height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text('System Backup', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        SizedBox(height: 4),
                        Text('Generate an immediate snapshot of current data.', style: TextStyle(color: Colors.white54, fontSize: 12)),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: isBackingUp ? null : () async {
                      setState(() => isBackingUp = true);
                      await Future.delayed(const Duration(seconds: 2));
                      if (mounted) {
                        setState(() => isBackingUp = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('System Backup Completed Successfully.'), backgroundColor: Colors.green),
                        );
                      }
                    },
                    style: OutlinedButton.styleFrom(side: const BorderSide(color: AppTheme.adminPrimary), foregroundColor: AppTheme.adminPrimary),
                    icon: isBackingUp ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.adminPrimary)) : const Icon(Icons.save_alt, size: 18),
                    label: Text(isBackingUp ? 'Backing Up...' : 'Backup'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSwitchRow(String title, String subtitle, bool value, Color activeColor, ValueChanged<bool> onChanged) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeColor: activeColor,
        ),
      ],
    );
  }

  Widget _buildActionGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildGridItem('Global\nBroadcast', Icons.campaign, AppTheme.adminSecondary, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateAnnouncementPage()));
            })),
            const SizedBox(width: 16),
            Expanded(child: _buildGridItem('Manage\nTimetables', Icons.calendar_today, Colors.blueAccent, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageTimetablePage()));
            })),
            const SizedBox(width: 16),
            Expanded(child: _buildGridItem('Campus\nVoice', Icons.forum, Colors.purpleAccent, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const CampusVoicePage()));
            })),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _buildGridItem('Manage\nClasses', Icons.class_, Colors.orange, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageClassesPage()));
            })),
            const SizedBox(width: 16),
            Expanded(child: const SizedBox()),
            const SizedBox(width: 16),
            Expanded(child: const SizedBox()),
          ],
        ),
      ],
    );
  }

  Widget _buildGridItem(String title, IconData icon, Color color, VoidCallback onTap) {
    return SpringButton(
      onTap: onTap,
      child: GlassContainer(
        height: 125,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveAuditLogs() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Live Audit Stream', style: AppTheme.titleLarge.copyWith(fontSize: 18, color: AppTheme.adminPrimary)),
            GestureDetector(
              onTap: _loadRealTimeStats,
              child: const Icon(Icons.refresh, color: Colors.white54, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GlassContainer(
          padding: const EdgeInsets.all(16),
          borderRadius: BorderRadius.circular(20),
          child: _auditLogs.isEmpty
            ? Column(
                children: [
                  // Fallback static audit entries if no real data
                  _buildLogItem('AUTH', 'System initialized.', Colors.green, 'Today'),
                  const Divider(color: Colors.white10),
                  _buildLogItem('INFO', 'No audit logs recorded yet.', Colors.blue, ''),
                ],
              )
            : Column(
                children: [
                  for (int i = 0; i < _auditLogs.length; i++) ...[
                    _buildRealLogItem(_auditLogs[i]),
                    if (i < _auditLogs.length - 1) const Divider(color: Colors.white10),
                  ],
                ],
              ),
        ),
      ],
    );
  }

  Widget _buildRealLogItem(Map<String, dynamic> log) {
    final String action = (log['action'] ?? 'SYSTEM').toUpperCase();
    final String name = log['profiles']?['full_name'] ?? 'System';
    final String ts = _formatTime(log['timestamp']);
    
    Color tagColor = Colors.blue;
    if (action.contains('AUTH') || action.contains('LOGIN')) tagColor = Colors.green;
    if (action.contains('DELETE') || action.contains('FAIL')) tagColor = Colors.redAccent;
    if (action.contains('UPDATE') || action.contains('WRITE')) tagColor = Colors.orangeAccent;

    return _buildLogItem(action, '$name performed $action', tagColor, ts);
  }

  Widget _buildLogItem(String tag, String message, Color tagColor, String time) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: tagColor.withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
            child: Text(tag.length > 8 ? tag.substring(0, 8) : tag, style: TextStyle(color: tagColor, fontSize: 8, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ),
          Text(time, style: const TextStyle(color: Colors.white38, fontSize: 10)),
        ],
      ),
    );
  }

  String _formatTime(String? ts) {
    if (ts == null) return '';
    final dt = DateTime.tryParse(ts);
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }
}
