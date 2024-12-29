import 'package:flutter/material.dart';

class PromotionsScreen extends StatelessWidget {
  const PromotionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Promotions'),
      ),
      body: const Center(
        child: Text('Promotions content goes here'),
      ),
    );
  }
} 