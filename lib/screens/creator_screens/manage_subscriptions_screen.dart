import 'package:flutter/material.dart';

class ManageSubscriptionsScreen extends StatelessWidget {
  const ManageSubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Subscriptions'),
      ),
      body: const Center(
        child: Text('Subscription management content goes here'),
      ),
    );
  }
} 