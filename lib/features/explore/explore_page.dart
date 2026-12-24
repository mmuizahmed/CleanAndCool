import 'package:flutter/material.dart';

import '../../core/store.dart';

class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key, required this.store, required this.go});

  final Store store;
  final ValueChanged<int> go;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.explore_outlined, size: 36, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          const Text('Explore · In development'),
        ],
      ),
    );
  }
}
