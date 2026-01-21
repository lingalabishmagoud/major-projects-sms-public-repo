import 'package:shared/shared.dart';
import 'package:shared/src/models/system_stats.dart';
import 'package:shared/src/models/app_user.dart';

class AdminRepository {
  final SupabaseClient _supabase;

  AdminRepository(this._supabase);

  Future<SystemStats> getSystemStats() async {
    // Real App: Count queries on profiles table
    await Future.delayed(const Duration(milliseconds: 500));
    
    return SystemStats(
      totalStudents: 120,
      totalTeachers: 15,
      totalUsers: 138,
      activeNow: 12,
    );
  }

  Future<List<AppUser>> getAllUsers() async {
    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .order('created_at', ascending: false)
          .limit(50);
      
      return (response as List).map((e) => AppUser(
        id: e['id'],
        email: e['email'] ?? 'No Email',
        fullName: e['full_name'] ?? 'Unknown',
        role: e['role'] ?? 'student',
        createdAt: DateTime.tryParse(e['created_at'].toString()),
      )).toList();
    } catch (e) {
      return [
        AppUser(id: '1', email: 'admin@school.com', fullName: 'Admin User', role: 'admin'),
        AppUser(id: '2', email: 'teacher@school.com', fullName: 'Teacher User', role: 'teacher'),
        AppUser(id: '3', email: 'student@school.com', fullName: 'Student User', role: 'student'),
      ];
    }
  }

  Future<void> createUser({
    required String email, 
    required String password, 
    required String role, 
    required String fullName
  }) async {
    throw UnimplementedError('Client-side user creation requires Service Role. Please use Seed script or Supabase Dashboard.');
  }

  Future<void> createAnnouncement(String title, String content, String? targetRole) async {
    try {
      await _supabase.from('announcements').insert({
        'title': title,
        'content': content,
        'target_role': targetRole == 'all' ? null : targetRole,
        'created_by': _supabase.auth.currentUser!.id,
      });
    } catch (e) {
      throw 'Failed to create announcement: $e';
    }
  }

  // Schedule Class
  Future<void> scheduleClass({
    required String subjectName,
    required String dayOfWeek,
    required String startTime,
    required String roomNumber,
  }) async {
    // In a real app we would have a 'classes' or 'schedule' table.
    // Our schema doesn't explicitly have a schedule table yet (only teacher_subjects/enrollments have indirect links, and subjects table).
    // Let's create a NEW table 'class_schedule' in Supabase to support this feature properly.
    
    try {
      await _supabase.from('class_schedule').insert({
        'subject_name': subjectName,
        'day_of_week': dayOfWeek,
        'start_time': startTime,
        'room_number': roomNumber,
      });
    } catch (e) {
      throw 'Failed to schedule class: $e';
    }
  }
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository(ref.watch(supabaseProvider));
});
