import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/user.dart';
import '../models/note.dart';

/// MockBackend provides a simple in-memory + SharedPreferences backed storage
/// for users and notes. It exposes synchronous-ish APIs but uses async for persistence.
class MockBackend {
  MockBackend._privateConstructor();
  static final MockBackend instance = MockBackend._privateConstructor();

  // Reactive current user notifier for simple state management
  final ValueNotifier<User?> currentUser = ValueNotifier<User?>(null);

  final List<User> _users = [];
  final List<Note> _notes = [];

  final _uuid = const Uuid();

  static const _usersKey = 'demo1_users_v1';
  static const _notesKey = 'demo1_notes_v1';
  static const _currentUserKey = 'demo1_current_user_v1';

  /// Initialize from persistent storage
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final usersJson = prefs.getString(_usersKey);
    final notesJson = prefs.getString(_notesKey);
    final currentUserJson = prefs.getString(_currentUserKey);

    if (usersJson != null) {
      try {
        final List decoded = json.decode(usersJson) as List;
        _users.clear();
        _users.addAll(
          decoded.map((e) => User.fromMap(e as Map<String, dynamic>)),
        );
      } catch (_) {}
    }

    if (notesJson != null) {
      try {
        final List decoded = json.decode(notesJson) as List;
        _notes.clear();
        _notes.addAll(
          decoded.map((e) => Note.fromMap(e as Map<String, dynamic>)),
        );
      } catch (_) {}
    }

    if (currentUserJson != null) {
      try {
        currentUser.value = User.fromJson(currentUserJson);
      } catch (_) {}
    }
  }

  /// Register a new user. Throws if email already exists or validation fails.
  Future<User> registerUser({
    required String name,
    required String email,
    required String dob,
    required String gender,
    required String institution,
    required String password,
  }) async {
    if (_users.any((u) => u.email.toLowerCase() == email.toLowerCase())) {
      throw Exception('Email already in use');
    }

    final user = User(
      id: _uuid.v4(),
      name: name,
      email: email,
      dob: dob,
      gender: gender,
      institution: institution,
      password: password,
    );

    _users.add(user);
    await _saveUsers();

    // Auto-login after registration
    currentUser.value = user;
    await _saveCurrentUser();
    return user;
  }

  /// Simple email/password login
  Future<User> loginUser({
    required String email,
    required String password,
  }) async {
    final user = _users.firstWhere(
      (u) =>
          u.email.toLowerCase() == email.toLowerCase() &&
          u.password == password,
      orElse: () => throw Exception('Invalid email or password'),
    );

    currentUser.value = user;
    await _saveCurrentUser();
    return user;
  }

  Future<void> logout() async {
    currentUser.value = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
  }

  /// Set token for currently logged in user (from server auth)
  Future<void> setCurrentUserToken(String token) async {
    final user = currentUser.value;
    if (user == null) return;
    final updated = User(
      id: user.id,
      name: user.name,
      email: user.email,
      dob: user.dob,
      gender: user.gender,
      institution: user.institution,
      password: user.password,
      token: token,
    );

    // update in users list if exists
    final idx = _users.indexWhere((u) => u.id == user.id);
    if (idx >= 0) _users[idx] = updated;

    currentUser.value = updated;
    await _saveUsers();
    await _saveCurrentUser();
  }

  // Notes APIs
  Future<List<Note>> getNotes() async {
    // return a copy to avoid accidental external modifications
    return List<Note>.from(_notes);
  }

  Future<Note> addNote({
    required String title,
    required String subject,
    required String content,
    String? fileName,
    String? fileUrl,
    String? fileType,
  }) async {
    final author = currentUser.value;
    if (author == null) throw Exception('Not authenticated');

    final note = Note(
      id: _uuid.v4(),
      title: title,
      subject: subject,
      content: content,
      authorId: author.id,
      createdAt: DateTime.now().toIso8601String(),
      fileName: fileName,
      fileUrl: fileUrl,
      fileType: fileType,
    );

    _notes.add(note);
    await _saveNotes();
    return note;
  }

  Future<void> deleteNote(String id) async {
    _notes.removeWhere((n) => n.id == id);
    await _saveNotes();
  }

  Future<User?> getUserById(String id) async {
    final idx = _users.indexWhere((u) => u.id == id);
    if (idx == -1) return null;
    return _users[idx];
  }

  // Persistence helpers
  Future<void> _saveUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = json.encode(_users.map((u) => u.toMap()).toList());
    await prefs.setString(_usersKey, encoded);
  }

  Future<void> _saveNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = json.encode(_notes.map((n) => n.toMap()).toList());
    await prefs.setString(_notesKey, encoded);
  }

  Future<void> _saveCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    if (currentUser.value == null) {
      await prefs.remove(_currentUserKey);
    } else {
      await prefs.setString(_currentUserKey, currentUser.value!.toJson());
    }
  }
}
