import 'package:http/http.dart' as http;

void main() async {
  try {
    var res = await http.get(Uri.parse('https://fra.cloud.appwrite.io/v1/health'));
    print('Response: \${res.statusCode}');
  } catch (e) {
    print('Error: \$e');
  }
}
