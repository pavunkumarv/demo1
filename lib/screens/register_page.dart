// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:demo1/services/mock_backend.dart';
import 'package:demo1/services/api_service.dart';
import 'package:demo1/utils/validators.dart';
import 'package:demo1/widgets/input_field.dart';
import 'package:demo1/widgets/primary_button.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _institutionController = TextEditingController();
  String _gender = 'Other';
  DateTime? _dob;
  bool _loading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _institutionController.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    // showDatePicker requires context; this is safe because we check mounted after the await
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (!mounted) return;
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _dob == null) {
      if (_dob == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select date of birth')),
        );
      }
      return;
    }

    setState(() => _loading = true);
    try {
      await MockBackend.instance.registerUser(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        dob: _dob!.toIso8601String(),
        gender: _gender,
        institution: _institutionController.text.trim(),
        password: _passwordController.text,
      );

      // Try to register on server as well (username == email)
      try {
        final resp = await ApiService.register(
          _emailController.text.trim(),
          _passwordController.text,
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
        );
        final token = resp['token'] as String?;
        if (token != null)
          await MockBackend.instance.setCurrentUserToken(token);
      } catch (_) {
        // ignore server registration failures
      }

      // After registration, app will update currentUser and main will redirect to home
      if (mounted) {
        Navigator.popUntil(context, (route) => route.isFirst);
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Create an account',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                InputField(
                  controller: _nameController,
                  label: 'Full Name',
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Name required' : null,
                ),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: _pickDob,
                  child: AbsorbPointer(
                    child: InputField(
                      controller: TextEditingController(
                        text: _dob == null
                            ? ''
                            : _dob!.toLocal().toString().split(' ').first,
                      ),
                      label: 'Date of Birth',
                      hintText: 'YYYY-MM-DD',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _gender,
                  items: const ["Male", "Female", "Other"]
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) => setState(() => _gender = v ?? 'Other'),
                  decoration: const InputDecoration(
                    filled: true,
                    fillColor: Color(0xFFECECEC),
                  ),
                ),
                const SizedBox(height: 12),
                InputField(
                  controller: _institutionController,
                  label: 'Institution',
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Institution required'
                      : null,
                ),
                const SizedBox(height: 12),
                InputField(
                  controller: _emailController,
                  label: 'Email',
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.validateEmail,
                ),
                const SizedBox(height: 12),
                InputField(
                  controller: _passwordController,
                  label: 'Password',
                  obscureText: true,
                  validator: Validators.validatePassword,
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  onPressed: _loading ? null : _submit,
                  label: 'Register',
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
