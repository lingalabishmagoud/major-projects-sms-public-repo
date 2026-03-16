import 'package:dart_appwrite/dart_appwrite.dart';

void main() async {
  var client = Client()
    .setEndpoint('https://fra.cloud.appwrite.io/v1')
    .setProject('69af2aab002f350ca4b1')
    .setKey('standard_1b5f1f5879780a27ec3644e5daf34466fa9a94c632465ca7d64c8f279bf9242997b507d32b8c555b9756b68ca56a67c7589c44fa55896633cc0ae5e76a6728a93dcc53a0c08fe945dc589e086416046585753b526bb07346a47f633111692114d177efcfb91e2b942c83eb9360167dda17ff059fbad8565fa619a8dba1f01cf3');

  var db = Databases(client);

  try {
    print('Creating attendance_sessions...');
    await db.createCollection(databaseId: 'sms_main_db', collectionId: 'attendance_sessions', name: 'Attendance Sessions');
    await db.createStringAttribute(databaseId: 'sms_main_db', collectionId: 'attendance_sessions', key: 'class_id', size: 36, xrequired: true);
    await db.createStringAttribute(databaseId: 'sms_main_db', collectionId: 'attendance_sessions', key: 'subject_id', size: 36, xrequired: true);
    await db.createStringAttribute(databaseId: 'sms_main_db', collectionId: 'attendance_sessions', key: 'teacher_id', size: 36, xrequired: true);
    await db.createStringAttribute(databaseId: 'sms_main_db', collectionId: 'attendance_sessions', key: 'qr_token', size: 100, xrequired: true);
    await db.createDatetimeAttribute(databaseId: 'sms_main_db', collectionId: 'attendance_sessions', key: 'expires_at', xrequired: true);
    await db.createStringAttribute(databaseId: 'sms_main_db', collectionId: 'attendance_sessions', key: 'status', size: 20, xrequired: true);
    print('Done.');
  } catch(e) { print('Msg: \$e'); }

  try {
    print('Creating attendance database...');
    // Not "attendance", usually "attendance_records" but let's see. 
    // In constant it says "attendance"
    await db.createCollection(databaseId: 'sms_main_db', collectionId: 'attendance', name: 'Attendance Records');
    await db.createStringAttribute(databaseId: 'sms_main_db', collectionId: 'attendance', key: 'session_id', size: 36, xrequired: true);
    await db.createStringAttribute(databaseId: 'sms_main_db', collectionId: 'attendance', key: 'student_id', size: 36, xrequired: true);
    await db.createStringAttribute(databaseId: 'sms_main_db', collectionId: 'attendance', key: 'class_id', size: 36, xrequired: true);
    await db.createStringAttribute(databaseId: 'sms_main_db', collectionId: 'attendance', key: 'subject_id', size: 36, xrequired: true);
    await db.createStringAttribute(databaseId: 'sms_main_db', collectionId: 'attendance', key: 'status', size: 20, xrequired: true); // present, absent
    await db.createBooleanAttribute(databaseId: 'sms_main_db', collectionId: 'attendance', key: 'manual', xrequired: true); 
    print('Done.');
  } catch(e) { print('Msg: \$e'); }
}
