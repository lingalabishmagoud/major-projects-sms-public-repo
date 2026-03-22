library shared;

export 'src/config/appwrite_constants.dart';
export 'src/services/auth_service.dart';
export 'src/services/campus_news_service.dart';
export 'src/services/admin_banner_service.dart';
export 'package:appwrite/appwrite.dart';
export 'package:flutter_riverpod/flutter_riverpod.dart';

// Student Features
export 'src/models/student_stats.dart';
export 'src/repositories/student_repository.dart';
export 'src/models/timetable_entry.dart';
export 'src/repositories/student_repository_timetable.dart';
export 'src/models/grade_entry.dart';
export 'src/repositories/student_repository_grades.dart';
export 'src/repositories/student_repository_assignments.dart';
export 'src/models/announcement.dart';
export 'src/repositories/study_material_repository.dart';

// Teacher Features
export 'src/models/assigned_subject.dart';
export 'src/models/enrolled_student.dart';
export 'src/repositories/teacher_repository.dart';
export 'src/repositories/teacher_repository_timetable.dart';
export 'src/repositories/teacher_repository_assignments.dart';
export 'src/models/attendance_record.dart';

// Admin Features
export 'src/models/system_stats.dart';
export 'src/models/app_user.dart';
export 'src/models/grading_template.dart';
export 'src/models/regulation.dart';
export 'src/models/grade_submission.dart';
export 'src/models/admin_notification.dart';
export 'src/repositories/admin_repository.dart';

// Leaves
export 'src/models/leave_request.dart';
export 'src/repositories/leave_repository.dart';

// Theme & Widgets
export 'src/theme/app_theme.dart';
export 'src/widgets/gradient_button.dart';
export 'src/widgets/styled_card.dart';
export 'src/providers/system_config_provider.dart';
export 'src/providers/global_sync_provider.dart';
export 'src/providers/auth_state_provider.dart';
export 'src/widgets/glass_container.dart';
export 'src/widgets/gradient_background.dart';
export 'src/widgets/spring_button.dart';
export 'src/widgets/user_profile_screen.dart';
export 'src/utils/image_utils.dart';
export 'src/utils/jntu_grading_schema.dart';
export 'src/widgets/campus_news_feed_page.dart';
export 'src/widgets/campus_news_detail_page.dart';
export 'src/widgets/campus_news_create_page.dart';
export 'src/services/notification_service.dart';
export 'src/widgets/notification_center_page.dart';
