import 'package:flutter/material.dart';
import 'package:demo1/services/mock_backend.dart';

/// Profile screen shows current user's details and logout button
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = MockBackend.instance.currentUser.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: user == null
            ? const Center(child: Text('No user logged in'))
            : Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            child: Text(
                              user.name.isNotEmpty ? user.name[0] : '?',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.name,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                Text(
                                  user.email,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () async {
                              await MockBackend.instance.logout();
                              if (!context.mounted) return;
                              Navigator.pushNamedAndRemoveUntil(
                                context,
                                '/',
                                (route) => false,
                              );
                            },
                            icon: const Icon(Icons.logout),
                            tooltip: 'Logout',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text('DOB: ${user.dob}'),
                      const SizedBox(height: 8),
                      Text('Gender: ${user.gender}'),
                      const SizedBox(height: 8),
                      Text('Institution: ${user.institution}'),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
