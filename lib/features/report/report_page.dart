import 'package:flutter/material.dart';

import '../../core/store.dart';

class ReportPage extends StatelessWidget {
  const ReportPage({super.key, required this.store, required this.go});

  final Store store;
  final ValueChanged<int> go;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.photo_camera_outlined, size: 36, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          const Text('Report · In development'),
        ],
      ),
    );
  }
}
