import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:demo1/services/api_service.dart';
import 'package:demo1/services/mock_backend.dart';
import 'package:demo1/widgets/input_field.dart';
import 'package:demo1/widgets/primary_button.dart';

class UploadNotesScreen extends StatefulWidget {
  const UploadNotesScreen({super.key});

  @override
  State<UploadNotesScreen> createState() => _UploadNotesScreenState();
}

class _UploadNotesScreenState extends State<UploadNotesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  String _subject = 'Math';
  bool _loading = false;
  PlatformFile? _pickedFile;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result == null || result.files.isEmpty) return;
    setState(() => _pickedFile = result.files.first);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final current = MockBackend.instance.currentUser.value;
      if (_pickedFile != null && current != null) {
        File? file;
        if (_pickedFile!.path != null) {
          file = File(_pickedFile!.path!);
        } else if (_pickedFile!.bytes != null) {
          final tmp = File('${Directory.systemTemp.path}/${_pickedFile!.name}');
          await tmp.writeAsBytes(_pickedFile!.bytes!);
          file = tmp;
        }

        if (file != null) {
          try {
            final uploaded = await ApiService.uploadNoteWithFile(
              title: _titleController.text.trim(),
              subject: _subject,
              content: _contentController.text.trim(),
              file: file,
              author: current.email,
              token: current.token,
            );

            // save a local copy with server info
            await MockBackend.instance.addNote(
              title: uploaded.title,
              subject: uploaded.subject,
              content: uploaded.content,
              fileName: uploaded.fileName,
              fileUrl: uploaded.fileUrl,
              fileType: uploaded.fileType,
            );

            if (mounted)
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Notes uploaded to server')),
              );
            _titleController.clear();
            _contentController.clear();
            setState(() => _pickedFile = null);
            return;
          } catch (e) {
            // fallback to local save below
          }
        }
      }

      // fallback: save locally without file
      await MockBackend.instance.addNote(
        title: _titleController.text.trim(),
        subject: _subject,
        content: _contentController.text.trim(),
      );
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Notes saved locally')));
      _titleController.clear();
      _contentController.clear();
      setState(() => _pickedFile = null);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed: ${e.toString()}')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Upload Notes")),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InputField(
                  controller: _titleController,
                  label: 'Title',
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Title required' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _subject,
                  items: const ['Math', 'Physics', 'Chemistry', 'CS']
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) => setState(() => _subject = v ?? 'Math'),
                ),
                const SizedBox(height: 12),
                InputField(
                  controller: _contentController,
                  label: 'Notes',
                  hintText: 'Enter notes content',
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Content required' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _pickFile,
                      icon: const Icon(Icons.attach_file),
                      label: const Text('Attach File'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _pickedFile?.name ?? 'No file selected',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  onPressed: _loading ? null : _submit,
                  label: 'Upload',
                  loading: _loading,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
