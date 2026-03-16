import 'dart:io';

void main() async {
  try {
    var httpClient = HttpClient();
    var request = await httpClient.getUrl(Uri.parse('https://fra.cloud.appwrite.io/v1/health'));
    var response = await request.close();
    print('Status: \${response.statusCode}');
  } catch (e) {
    print('Error: \$e');
  }
}
