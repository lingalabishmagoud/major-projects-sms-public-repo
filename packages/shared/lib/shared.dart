library shared;

export 'src/config/supabase_constants.dart';
export 'src/services/auth_service.dart';
export 'package:supabase_flutter/supabase_flutter.dart';
export 'package:flutter_riverpod/flutter_riverpod.dart';

// Student Features
export 'src/models/student_stats.dart';
export 'src/repositories/student_repository.dart';
export 'src/models/timetable_entry.dart';
export 'src/repositories/student_repository_timetable.dart';
export 'src/models/grade_entry.dart';
export 'src/repositories/student_repository_grades.dart';
export 'src/models/announcement.dart'; // Added

// Teacher Features
export 'src/models/assigned_subject.dart';
export 'src/models/enrolled_student.dart';
export 'src/repositories/teacher_repository.dart';
export 'src/models/attendance_record.dart'; // Added

// Admin Features
export 'src/models/system_stats.dart';
export 'src/models/app_user.dart';
export 'src/repositories/admin_repository.dart';

// Theme & Widgets
export 'src/theme/app_theme.dart';
export 'src/widgets/gradient_button.dart';
export 'src/widgets/styled_card.dart';
export 'src/widgets/profile_page.dart';
export 'src/widgets/glass_container.dart';
export 'src/widgets/gradient_background.dart';
export 'src/widgets/spring_button.dart';
