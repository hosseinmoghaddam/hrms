import 'package:flutter/material.dart';
import 'screens/login.dart';
import 'screens/home.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HRMS',
      theme: ThemeData(
        // This is the theme of your application.
        //
        // Try running your application with "flutter run". You'll see the
        // application has a blue toolbar. Then, without quitting the app, try
        // changing the primarySwatch below to Colors.green and then invoke
        // "hot reload" (press "r" in the console where you ran "flutter run",
        // or simply save your changes to "hot reload" in a Flutter IDE).
        // Notice that the counter didn't reset back to zero; the application
        // is not restarted.
        primarySwatch: Colors.blue,
      ),
      home: const LoginScreen(),
      routes: {
        // اگر جایی به صورت مستقیم به این route می‌روید، می‌توانید
        // site/user/cookie را از arguments بخوانید.
        '/home': (context) {
          final args =
              ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;

          return HomeScreen(
            user: args?['user'] as String?,
            site: args?['site'] as String?,
            cookie: args?['cookie'] as String?,
          );
        },
      },
    );
  }
}
