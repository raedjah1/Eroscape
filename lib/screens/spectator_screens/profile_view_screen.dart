import 'package:flutter/material.dart';

// Stub file for ProfileViewScreen
class ProfileViewScreen extends StatelessWidget {
  final String userId;
  
  const ProfileViewScreen({
    super.key,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile View'),
      ),
      body: const Center(
        child: Text('Profile View Screen'),
      ),
    );
  }
} 