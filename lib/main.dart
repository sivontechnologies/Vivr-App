import 'package:flutter/material.dart';

void main() {
  runApp(const VivrApp());
}

class VivrApp extends StatelessWidget {
  const VivrApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vivr',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const VivrHomePage(),
    );
  }
}

class VivrHomePage extends StatelessWidget {
  const VivrHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Vivr'),
      ),
      body: const Center(
        child: Text(
          'Welcome to Vivr!',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

