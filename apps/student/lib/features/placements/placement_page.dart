import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'package:appwrite/appwrite.dart';
import 'package:shared/src/config/appwrite_constants.dart';
import 'package:intl/intl.dart';

class PlacementCellPage extends StatefulWidget {
  const PlacementCellPage({super.key});

  @override
  State<PlacementCellPage> createState() => _PlacementCellPageState();
}

class _PlacementCellPageState extends State<PlacementCellPage> {
  List<Map<String, dynamic>> _placements = [];
  bool _loading = true;
  late final Databases _databases;

  @override
  void initState() {
    super.initState();
    final client = Client().setEndpoint(AppwriteConstants.endpoint).setProject(AppwriteConstants.projectId);
    _databases = Databases(client);
    _loadPlacements();
  }

  Future<void> _loadPlacements() async {
    setState(() => _loading = true);
    try {
      final res = await _databases.listDocuments(
        databaseId: AppwriteConstants.databaseId,
        collectionId: AppwriteConstants.placementsCollection,
        queries: [Query.orderDesc(r'$createdAt'), Query.limit(50)],
      );
      if (mounted) {
        setState(() {
          _placements = res.documents.map((d) => {'id': d.$id, ...d.data}).toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _placements.where((p) => (p['status'] ?? 'Active') == 'Active').toList();
    final closed = _placements.where((p) => (p['status'] ?? '') == 'Closed').toList();

    return Scaffold(
      body: Stack(
        children: [
          const GradientBackground(child: SizedBox.expand()),
          SafeArea(
            child: Column(
              children: [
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
                      Text('PLACEMENT CELL', style: AppTheme.titleLarge),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.refresh, color: Colors.white54),
                        onPressed: _loadPlacements,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _loading
                    ? const Center(child: CircularProgressIndicator(color: AppTheme.neonCyan))
                    : ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          _buildPromoCard(active.length),
                          const SizedBox(height: 28),
                          if (active.isNotEmpty) ...[
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.greenAccent.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text('ACTIVE DRIVES', style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 11)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            ...active.map((p) => Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _buildJobCard(p),
                            )),
                          ],
                          if (active.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Center(child: Text('No active placement drives at the moment.', style: TextStyle(color: Colors.white54))),
                            ),
                          if (closed.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.redAccent.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text('CLOSED DRIVES', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 11)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            ...closed.map((p) => Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _buildJobCard(p),
                            )),
                          ],
                          const SizedBox(height: 80),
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

  Widget _buildPromoCard(int activeCount) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A5F), Color(0xFF0E7490)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Color(0xFF0E7490), blurRadius: 20, offset: Offset(0,5))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('PLACEMENT CELL', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 2)),
                const SizedBox(height: 8),
                Text('$activeCount Active Drives', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text('Check eligibility & apply before deadlines!', style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(16)),
            child: const Icon(Icons.work_outline, color: Colors.white, size: 32),
          ),
        ],
      ),
    );
  }

  Widget _buildJobCard(Map<String, dynamic> p) {
    final company = p['company_name'] ?? 'Company';
    final role = p['role'] ?? 'Role';
    final package = p['package'] ?? 'N/A';
    final eligibility = p['eligibility'] ?? '';
    final location = p['location'] ?? '';
    final status = p['status'] ?? 'Active';
    final deadline = p['deadline'];
    final isActive = status == 'Active';

    String deadlineStr = '';
    if (deadline != null) {
      try {
        final dt = DateTime.parse(deadline);
        deadlineStr = DateFormat('MMM dd, yyyy').format(dt);
      } catch (_) {
        deadlineStr = deadline;
      }
    }

    return GlassContainer(
      padding: const EdgeInsets.all(20),
      borderRadius: BorderRadius.circular(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [Colors.white.withOpacity(0.2), Colors.white.withOpacity(0.1)]),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white24),
                ),
                child: Center(child: Text(company[0], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.white))),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(company, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                    Text(role, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isActive ? Colors.greenAccent.withOpacity(0.15) : Colors.redAccent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(status, style: TextStyle(
                  color: isActive ? Colors.greenAccent : Colors.redAccent,
                  fontSize: 11, fontWeight: FontWeight.bold,
                )),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white10),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.currency_rupee, color: AppTheme.neonGreen, size: 16),
              const SizedBox(width: 6),
              Text(package, style: const TextStyle(color: AppTheme.neonGreen, fontWeight: FontWeight.bold, fontSize: 15)),
              const Spacer(),
              if (location.isNotEmpty) ...[
                const Icon(Icons.location_on, color: Colors.white54, size: 14),
                const SizedBox(width: 4),
                Text(location, style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ],
          ),
          if (eligibility.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.school, color: Colors.white38, size: 14),
                const SizedBox(width: 6),
                Expanded(child: Text(eligibility, style: const TextStyle(color: Colors.white54, fontSize: 12))),
              ],
            ),
          ],
          if (deadlineStr.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.calendar_today, color: Colors.orangeAccent, size: 14),
                const SizedBox(width: 6),
                Text('Deadline: $deadlineStr', style: const TextStyle(color: Colors.orangeAccent, fontSize: 12)),
              ],
            ),
          ],
          if (isActive) ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.neonCyan,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Application interest registered for $company!')),
                ),
                child: const Text('Express Interest', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
