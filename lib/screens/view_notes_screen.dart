import 'package:flutter/material.dart';
import 'package:demo1/services/mock_backend.dart';
import 'package:demo1/models/note.dart';
import 'package:demo1/services/api_service.dart';
import 'package:url_launcher/url_launcher.dart';

class ViewNotesScreen extends StatefulWidget {
  const ViewNotesScreen({super.key});

  @override
  State<ViewNotesScreen> createState() => _ViewNotesScreenState();
}

class _ViewNotesScreenState extends State<ViewNotesScreen> {
  late Future<List<Note>> _notesFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    // Combine local and server notes where available. Server notes come with author and file_url.
    _notesFuture =
        Future.wait([
          MockBackend.instance.getNotes(),
          ApiService.fetchNotes().catchError((_) => <Note>[]),
        ]).then((lists) {
          final local = lists[0];
          final remote = lists[1];
          final map = <String, Note>{};
          for (final n in local) {
            map[n.id] = n;
          }
          for (final n in remote) {
            map[n.id] = n; // remote overwrites local if ids match
          }
          final combined = map.values.toList();
          combined.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return combined;
        });
  }

  Future<void> _deleteNote(String id) async {
    // Try server delete; also remove local copy
    try {
      final token = MockBackend.instance.currentUser.value?.token;
      await ApiService.deleteNote(id, token: token);
    } catch (_) {}
    await MockBackend.instance.deleteNote(id);
    if (!mounted) return;
    setState(() => _load());
    if (mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Note deleted')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('View Notes')),
      body: FutureBuilder<List<Note>>(
        future: _notesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final notes = snapshot.data ?? [];
          if (notes.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.note, size: 64, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('No notes uploaded yet', style: TextStyle(fontSize: 18)),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _load());
              await _notesFuture;
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: notes.length,
              itemBuilder: (context, index) {
                final n = notes[index];
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: ListTile(
                    title: Text(n.title),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${n.subject} • ${DateTime.parse(n.createdAt).toLocal().toString().split('.').first}',
                        ),
                        if (n.authorName != null || n.authorEmail != null)
                          Text(
                            'By: ${n.authorName ?? n.authorId}${n.authorEmail != null ? ' (${n.authorEmail})' : ''}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (n.fileUrl != null)
                          IconButton(
                            icon: const Icon(
                              Icons.open_in_new,
                              color: Colors.blue,
                            ),
                            onPressed: () async {
                              final url = '${ApiService.baseUrl}${n.fileUrl}';
                              try {
                                final uri = Uri.parse(url);
                                final success = await launchUrl(uri);
                                if (!mounted) return;
                                if (success == false) {
                                  // ignore: use_build_context_synchronously
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Could not open file'),
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (!mounted) return;
                                // ignore: use_build_context_synchronously
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Could not open file'),
                                  ),
                                );
                              }
                            },
                          ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteNote(n.id),
                        ),
                      ],
                    ),
                    onTap: () => showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: Text(n.title),
                        content: SingleChildScrollView(child: Text(n.content)),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
