import 'package:appwrite/appwrite.dart';
import 'dart:io';

void main() async {
  var client = Client()
    .setEndpoint('https://fra.cloud.appwrite.io/v1')
    .setProject('69af2aab002f350ca4b1')
    .setKey('standard_1b5f1f5879780a27ec3644e5daf34466fa9a94c632465ca7d64c8f279bf9242997b507d32b8c555b9756b68ca56a67c7589c44fa55896633cc0ae5e76a6728a93dcc53a0c08fe945dc589e086416046585753b526bb07346a47f633111692114d177efcfb91e2b942c83eb9360167dda17ff059fbad8565fa619a8dba1f01cf3'); // using the key from MCP config

  var db = Databases(client);
  try {
    var cols = await db.listCollections(databaseId: 'sms_main_db');
    for (var col in cols.collections) {
      print('Collection: \${col.name} (\${col.\$id})');
    }
  } catch(e) {
    print('Error: \$e');
  }
}
