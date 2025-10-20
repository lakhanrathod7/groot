import 'package:flutter/material.dart';
import 'package:groot/views/splash_screen.dart';
import 'package:provider/provider.dart';

import 'viewmodels/post_viewmodel.dart';

void main() {
  // Provider is used to manage the ViewModel's lifecycle
  runApp(
    ChangeNotifierProvider(
      create: (_) => PostViewModel(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Offline Sync App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        // Enhance typography for a better look
        textTheme: const TextTheme(
          titleLarge: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
          bodyMedium: TextStyle(fontSize: 14),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}