import 'package:flutter/material.dart';

class WithdrawEarningsScreen extends StatelessWidget {
  const WithdrawEarningsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Withdraw Earnings'),
      ),
      body: const Center(
        child: Text('Earnings withdrawal content goes here'),
      ),
    );
  }
} 