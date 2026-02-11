import 'dart:convert';

/// Note model for storing uploaded notes in mock backend
class Note {
  final String id;
  final String title;
  final String subject;
  final String content;
  final String authorId; // local author id or username
  final String createdAt; // ISO string
  final String? fileName; // server-stored filename
  final String? fileUrl; // public url for the file
  final String? fileType; // extension
  final String? authorName; // optional author display name from server
  final String? authorEmail; // optional author email from server

  Note({
    required this.id,
    required this.title,
    required this.subject,
    required this.content,
    required this.authorId,
    required this.createdAt,
    this.fileName,
    this.fileUrl,
    this.fileType,
    this.authorName,
    this.authorEmail,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'subject': subject,
      'content': content,
      'authorId': authorId,
      'createdAt': createdAt,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'fileType': fileType,
      'authorName': authorName,
      'authorEmail': authorEmail,
    };
  }

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      subject: map['subject'] ?? '',
      content: map['content'] ?? '',
      authorId: map['authorId'] ?? map['author'] ?? '',
      createdAt: map['createdAt'] ?? map['created_at'] ?? '',
      fileName: map['fileName'] ?? map['filename'],
      fileUrl: map['fileUrl'] ?? map['file_url'],
      fileType: map['fileType'] ?? map['filetype'],
      authorName: map['author_name'],
      authorEmail: map['author_email'],
    );
  }

  String toJson() => json.encode(toMap());

  factory Note.fromJson(String s) => Note.fromMap(json.decode(s));
}
