import 'package:flutter/material.dart';

import 'views.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Terminal',
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      home: HomeView(),
    );
  }
}
