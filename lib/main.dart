import 'package:flutter/material.dart';

import 'core/store.dart';
import 'core/theme.dart';
import 'features/explore/explore_page.dart';
import 'features/missions/missions_page.dart';
import 'features/report/report_page.dart';
import 'features/rewards/rewards_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = Store();
  await store.load();
  runApp(CleanAndCoolApp(store: store));
}

class CleanAndCoolApp extends StatelessWidget {
  const CleanAndCoolApp({super.key, required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Clean & Cool',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: _Shell(store: store),
    );
  }
}

enum _Demo { muiz, sara, heat, reset }

class _Shell extends StatefulWidget {
  const _Shell({required this.store});

  final Store store;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int _index = 0;
  int _generation = 0;

  Store get store => widget.store;

  void go(int index) {
    if (mounted && index >= 0 && index < 4) {
      setState(() => _index = index);
    }
  }

  Future<void> _demo(_Demo action) async {
    switch (action) {
      case _Demo.muiz:
      case _Demo.sara:
        await store.switchUser(action.name);
        break;
      case _Demo.heat:
        await store.setHot(!store.hot);
        return;
      case _Demo.reset:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Reset demo data?'),
            content: const Text('This clears all local changes on this device.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Reset'),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
        await store.reset();
        break;
    }
    // Forget unsaved form state when the demo account or dataset changes.
    if (mounted) {
      setState(() {
        _generation++;
        _index = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          centerTitle: false,
          titleSpacing: 16,
          title: const Text('Clean & Cool', overflow: TextOverflow.ellipsis),
          actions: [
            PopupMenuButton<_Demo>(
              tooltip: 'Demo controls',
              onSelected: _demo,
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: _Demo.muiz,
                  child: Text('Switch to Muiz (adult)'),
                ),
                const PopupMenuItem(
                  value: _Demo.sara,
                  child: Text('Switch to Sara (adult)'),
                ),
                PopupMenuItem(
                  value: _Demo.heat,
                  child: Text(store.hot ? 'End demo heat alert' : 'Simulate heat alert'),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: _Demo.reset,
                  child: Text('Reset demo data'),
                ),
              ],
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      store.hot ? Icons.warning_amber_rounded : Icons.wb_sunny_outlined,
                      color: store.hot ? AppColors.alert : AppColors.teal,
                      size: 19,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      store.userId == 'muiz' ? 'Demo · Muiz' : 'Demo · Sara',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const Icon(Icons.expand_more),
                  ],
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: IndexedStack(
            key: ValueKey(_generation),
            index: _index,
            children: [
              ExplorePage(store: store, go: go),
              ReportPage(store: store, go: go),
              MissionsPage(store: store, go: go),
              RewardsPage(store: store, go: go),
            ],
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: go,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'Explore'),
            NavigationDestination(icon: Icon(Icons.photo_camera_outlined), label: 'Report'),
            NavigationDestination(icon: Icon(Icons.work_outline), label: 'My work'),
            NavigationDestination(icon: Icon(Icons.emoji_events_outlined), label: 'Rewards'),
          ],
        ),
      ),
    );
  }
}
