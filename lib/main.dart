import 'package:flutter/material.dart';

void main() {
  runApp(const MyShadowingApp());
}

class MyShadowingApp extends StatelessWidget {
  const MyShadowingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My-Shadowing',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const Scaffold(
        body: Center(
          child: Text('My-Shadowing'),
        ),
      ),
    );
  }
}
