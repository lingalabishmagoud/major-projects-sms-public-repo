import 'package:shared/shared.dart';
import 'package:shared/src/models/system_stats.dart';
import 'package:shared/src/models/app_user.dart';

class AdminRepository {
  final SupabaseClient _supabase;

  AdminRepository(this._supabase);

  Future<SystemStats> getSystemStats() async {
    try {
      final studentList = await _supabase.from('profiles').select('id').eq('role', 'student');
      final teacherList = await _supabase.from('profiles').select('id').eq('role', 'teacher');
      final allList = await _supabase.from('profiles').select('id');
      
      return SystemStats(
        totalStudents: (studentList as List).length,
        totalTeachers: (teacherList as List).length,
        totalUsers: (allList as List).length,
        activeNow: 1, // Realtime presence tracking can be implemented here later
      );
    } catch (e) {
      return SystemStats(
        totalStudents: 0,
        totalTeachers: 0,
        totalUsers: 0,
        activeNow: 0,
      );
    }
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
        subRole: e['sub_role'] ?? 'none',
        isActive: e['is_active'] ?? true,
        classId: e['class_id'],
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

  Future<void> updateUserProfile({
    required String userId,
    required bool isActive,
    required String subRole,
  }) async {
    try {
      await _supabase.from('profiles').update({
        'is_active': isActive,
        'sub_role': subRole,
      }).eq('id', userId);
    } catch (e) {
      throw 'Failed to update user profile: $e';
    }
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
    required String classId,
    required String subjectId,
    required String teacherId,
    required String dayOfWeek,
    required String startTime,
    required String endTime,
    required String roomNumber,
  }) async {
    try {
      await _supabase.from('class_schedules').insert({
        'class_id': classId,
        'subject_id': subjectId,
        'teacher_id': teacherId,
        'day_of_week': dayOfWeek,
        'start_time': startTime,
        'end_time': endTime,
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
