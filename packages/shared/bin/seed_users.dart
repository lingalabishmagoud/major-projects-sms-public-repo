import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared/src/config/supabase_constants.dart';

Future<void> main() async {
  print('Initializing Supabase for seeding (via HTTP)...');
  
  final baseUrl = SupabaseConstants.url;
  final apiKey = SupabaseConstants.anonKey;
  final authUrl = Uri.parse('$baseUrl/auth/v1/signup');

  final users = [
    {
      'email': 'student@school.com',
      'password': 'password123',
      'role': 'student',
      'name': 'Student User'
    },
    {
      'email': 'teacher@school.com',
      'password': 'password123',
      'role': 'teacher',
      'name': 'Teacher User'
    },
    {
      'email': 'admin@school.com',
      'password': 'password123',
      'role': 'admin',
      'name': 'Admin User'
    },
  ];

  final headers = {
    'apikey': apiKey,
    'Authorization': 'Bearer $apiKey',
    'Content-Type': 'application/json',
  };

  for (final user in users) {
    try {
      print('Creating user: ${user['email']} (${user['role']})...');
      
      final body = jsonEncode({
        'email': user['email'],
        'password': user['password'],
        'data': {
          'role': user['role'],
          'full_name': user['name'],
        },
      });

      final response = await http.post(authUrl, headers: headers, body: body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('✅ Success: ${user['email']}');
      } else {
        final err = jsonDecode(response.body);
        // If user already registered, Supabase might return error or 200 with user data.
        if (err['msg'] != null || err['message'] != null) {
             print('⚠️ Result for ${user['email']}: ${err['msg'] ?? err['message']}');
        } else {
             print('⚠️ Unexpected status ${response.statusCode}: ${response.body}');
        }
      }
    } catch (e) {
      print('❌ Error for ${user['email']}: $e');
    }
  }
  
  print('\n-----------------------------------------------------------');
  print('SEEDING COMPLETE');
  print('Use these credentials to login:');
  for(final user in users) {
     print('${user['role']?.toUpperCase()}: ${user['email']} / ${user['password']}');
  }
  print('-----------------------------------------------------------');
}
