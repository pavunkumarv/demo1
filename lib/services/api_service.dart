import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/note.dart';

class ApiService {
  static const String baseUrl = "http://127.0.0.1:5000";

  // REGISTER
  // returns parsed JSON response (including token when available)
  static Future<Map<String, dynamic>> register(
    String username,
    String password, {
    String? name,
    String? email,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/register"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "username": username,
        "password": password,
        "name": name,
        "email": email,
      }),
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data;
  }

  // LOGIN
  // returns parsed JSON response (including token when available)
  static Future<Map<String, dynamic>> login(
    String username,
    String password,
  ) async {
    final response = await http.post(
      Uri.parse("$baseUrl/login"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"username": username, "password": password}),
    );

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data;
  }

  // Fetch notes
  static Future<List<Note>> fetchNotes() async {
    final res = await http.get(Uri.parse('$baseUrl/notes'));
    if (res.statusCode != 200) throw Exception('Failed to fetch notes');
    final List data = json.decode(res.body) as List;
    return data.map((e) => Note.fromMap(e as Map<String, dynamic>)).toList();
  }

  // Upload note with optional file
  static Future<Note> uploadNoteWithFile({
    required String title,
    required String subject,
    String? content,
    File? file,
    String? author,
    String? token,
  }) async {
    final uri = Uri.parse('$baseUrl/notes');
    final request = http.MultipartRequest('POST', uri);
    request.fields['title'] = title;
    request.fields['subject'] = subject;
    if (content != null) request.fields['content'] = content;
    // server sets author from token; keep author field only for backward compatibility
    if (author != null) request.fields['author'] = author;

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    if (file != null) {
      final stream = http.ByteStream(file.openRead());
      final length = await file.length();
      final multipart = http.MultipartFile(
        'file',
        stream,
        length,
        filename: file.path.split('/').last,
      );
      request.files.add(multipart);
    }

    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode != 201) throw Exception('Upload failed: ${res.body}');
    final data = json.decode(res.body) as Map<String, dynamic>;
    return Note.fromMap(data);
  }

  // Delete note (requires token if note is server-side)
  static Future<void> deleteNote(String id, {String? token}) async {
    final uri = Uri.parse('$baseUrl/notes/$id');
    final headers = <String, String>{};
    if (token != null) headers['Authorization'] = 'Bearer $token';
    final res = await http.delete(uri, headers: headers);
    if (res.statusCode != 200) throw Exception('Delete failed');
  }
}
