import 'package:flutter/material.dart';
import 'package:demo1/screens/login_page.dart';
import 'package:demo1/screens/home_screen.dart';
import 'package:demo1/utils/theme.dart';
import 'package:demo1/services/mock_backend.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Initialize mock backend (loads persisted users/notes if any)
  await MockBackend.instance.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: MockBackend.instance.currentUser,
      builder: (context, value, child) {
        final loggedIn = value != null;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'NoteShare',
          theme: appTheme,
          // Use named routes for easier navigation
          initialRoute: loggedIn ? '/home' : '/',
          routes: {
            '/': (context) => const LoginPage(),
            '/home': (context) => const HomeScreen(),
          },
        );
      },
    );
  }
}
