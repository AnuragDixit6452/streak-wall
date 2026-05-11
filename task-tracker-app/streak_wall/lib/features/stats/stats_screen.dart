import 'package:flutter/material.dart';
import '../../app/app_theme.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Insights')),
      body: const Center(
        child: Text(
          'Weekly trends — coming in next phase',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      ),
    );
  }
}
