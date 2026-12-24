import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'core/demo_sync.dart';
import 'core/evidence.dart';
import 'core/store.dart';
import 'core/streak.dart';
import 'core/theme.dart';
import 'core/volunteer_avatar.dart';
import 'features/explore/explore_page.dart';
import 'features/missions/missions_page.dart';
import 'features/report/report_page.dart';
import 'features/rewards/rewards_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = Store();
  try {
    await store.load();
    runApp(CleanAndCoolApp(store: store));
  } catch (_) {
    runApp(MaterialApp(theme: buildTheme(), home: _Recovery(store: store)));
  }
}

class _Recovery extends StatelessWidget {
  const _Recovery({required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) => Scaffold(
      body: Center(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                const Text(
                    'Could not read the local demo. Check device storage, then retry.'),
                FilledButton(onPressed: main, child: const Text('Retry')),
                TextButton(
                    onPressed: () async {
                      if (await _confirm(
                          context,
                          'Reset local data?',
                          'This deletes all reports, bags and streaks on this device.',
                          'Reset')) {
                        try {
                          await store.reset();
                          await main();
                        } catch (_) {
                          if (context.mounted)
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Storage unavailable.')));
                        }
                      }
                    },
                    child: const Text('Reset local demo')),
              ]))));
}

Future<bool> _confirm(
        BuildContext context, String title, String text, String action) async =>
    await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
                scrollable: true,
                title: Text(title),
                content: Text(text),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(action)),
                ])) ??
    false;

class CleanAndCoolApp extends StatelessWidget {
  const CleanAndCoolApp(
      {super.key, required this.store, this.sync, this.pick = pickEvidence});

  final Store store;
  final DemoSync? sync;
  final Future<String?> Function(ImageSource) pick;

  @override
  Widget build(BuildContext context) => MaterialApp(
      title: 'Clean & Cool',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: _Shell(store: store, sync: sync, pick: pick));
}

enum _Demo { muiz, sara, heat, save, restore, reset }

class _Shell extends StatefulWidget {
  const _Shell({required this.store, this.sync, required this.pick});
  final Future<String?> Function(ImageSource) pick;
  final Store store;
  final DemoSync? sync;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> with WidgetsBindingObserver {
  int _index = 0;
  int _generation = 0;
  int _bagView = 0;
  bool _busy = false;
  bool _conflict = false;
  int? _savedRevision;
  late final DemoSync _sync = widget.sync ?? DemoSync();
  Store get store => widget.store;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleRefresh();
  }

  void _scheduleRefresh() {
    _midnight?.cancel();
    final pkt = DateTime.now().toUtc().add(const Duration(hours: 5));
    final next = DateTime.utc(pkt.year, pkt.month, pkt.day + 1);
    _midnight = Timer(next.difference(pkt), () {
      if (mounted) setState(_scheduleRefresh);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(_scheduleRefresh);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnight?.cancel();
    if (widget.sync == null) _sync.close();
    super.dispose();
  }

  void go(int index, {bool fromMission = false}) {
    if (!mounted || index < 0 || index >= 4) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      if (fromMission && index == 3) _bagView++;
      _index = index;
    });
  }

  Future<bool> _restore() async {
    final revision = store.revision;
    final copy = await _sync.read();
    if (!mounted ||
        !await _confirm(
            context,
            'Restore version ${copy.version}?',
            "${copy.state['reports'].length} sites and ${copy.state['bags'].length} bags will replace local changes and drafts. You’ll keep your demo identity.",
            'Restore')) return false;
    if (!mounted) return false;
    await _sync.restore(store, copy, revision);
    _savedRevision = store.revision;
    _conflict = false;
    if (mounted) _announce('Restored demo v${copy.version}');
    return true;
  }

  void _announce(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _demo(_Demo action) async {
    if (_busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    try {
      switch (action) {
        case _Demo.muiz:
        case _Demo.sara:
          if (store.userId == action.name) return;
          await store.switchUser(action.name);
          break;
        case _Demo.heat:
          await store.setHot(!store.hot);
          return;
        case _Demo.reset:
          if (!await _confirm(
                  context,
                  'Reset demo data?',
                  'This clears reports, bags, streaks and drafts on this device. The service copy stays as it is.',
                  'Reset') ||
              !mounted) return;
          await store.reset();
          break;
        case _Demo.save:
          if (!await _confirm(
                  context,
                  'Save demo?',
                  'Send this rehearsal’s photos, pins, notes and bag records to the configured demo service. Only use staged, non-personal data.',
                  'Save') ||
              !mounted) return;
          final revision = store.revision;
          final version = await _sync.save(store);
          _savedRevision = revision;
          _conflict = false;
          if (mounted) _announce('Saved demo v$version');
          return;
        case _Demo.restore:
          if (!await _restore()) return;
          break;
      }
      if (mounted)
        setState(() {
          _generation++;
          _index = 0;
        });
    } on Conflict {
      _conflict = true;
      if (mounted &&
          await _confirm(
              context,
              'Conflict · keep local or reload?',
              'The saved version has changed. Cancel to keep this device’s copy or review the newer backup.',
              'Review backup') &&
          mounted) {
        setState(() => _busy = false);
        await _demo(_Demo.restore);
      }
    } catch (e) {
      if (!mounted) return;
      final message = e is StateError
          ? e.message
          : e is FormatException
              ? 'The backup is invalid. Check the service data.'
              : 'Could not reach the service. Check your connection and retry.';
      if (await _confirm(context, 'Demo action failed', message, 'Retry') &&
          mounted) {
        setState(() => _busy = false);
        await _demo(action);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _header() {
    final active = store.userId == 'muiz' ? 'Muiz' : 'Sara';
    final status = _conflict
        ? 'Conflict'
        : _savedRevision == store.revision
            ? 'Saved'
            : 'Local only';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(children: [
        PopupMenuButton<_Demo>(
          tooltip: 'Demo controls',
          onSelected: _demo,
          position: PopupMenuPosition.under,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          itemBuilder: (_) => [
            PopupMenuItem(
                enabled: false, child: Text('Demo · $active · $status')),
            const PopupMenuItem(
                value: _Demo.muiz, child: Text('Switch to Muiz (adult)')),
            const PopupMenuItem(
                value: _Demo.sara, child: Text('Switch to Sara (adult)')),
            PopupMenuItem(
                value: _Demo.heat,
                child: Text(
                    store.hot ? 'End demo heat alert' : 'Simulate heat alert')),
            const PopupMenuDivider(),
            PopupMenuItem(
                enabled: _sync.configured,
                value: _Demo.save,
                child: const Text('Save demo')),
            PopupMenuItem(
                enabled: _sync.configured,
                value: _Demo.restore,
                child: const Text('Restore demo')),
            if (!_sync.configured)
              const PopupMenuItem(
                  enabled: false, child: Text('Service not configured')),
            const PopupMenuDivider(),
            const PopupMenuItem(
                value: _Demo.reset, child: Text('Reset demo data')),
          ],
          child: Material(
              color: Colors.white,
              shape: const StadiumBorder(),
              elevation: 2,
              shadowColor: Colors.black38,
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(3, 3, 6, 3),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    VolunteerAvatar(userId: store.userId, size: 42),
                    const Icon(Icons.expand_more_rounded, size: 18),
                  ]))),
        ),
        Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_index == 0 ? 'Karachi' : 'Clean & Cool',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  height: 1.12,
                  shadows: [Shadow(color: Colors.white, blurRadius: 6)])),
          Text('Demo · $active',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  shadows: [Shadow(color: Colors.white, blurRadius: 6)])),
        ])),
        StreakButton(store: store),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: store,
        builder: (context, _) => Scaffold(
          body: SafeArea(
              child: Center(
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Stack(fit: StackFit.expand, children: [
                        IndexedStack(
                            key: ValueKey(_generation),
                            index: _index,
                            children: [
                              ExplorePage(store: store, go: go),
                              Padding(
                                  padding: const EdgeInsets.only(top: 62),
                                  child: ReportPage(
                                      store: store, go: go, pick: widget.pick)),
                              Padding(
                                  padding: const EdgeInsets.only(top: 62),
                                  child: MissionsPage(
                                      store: store,
                                      pickPhoto: widget.pick,
                                      go: (i) => go(i, fromMission: true))),
                              Padding(
                                  padding: const EdgeInsets.only(top: 62),
                                  child: RewardsPage(
                                      key: ValueKey(_bagView),
                                      store: store,
                                      go: go)),
                            ]),
                        Align(
                            alignment: Alignment.topCenter,
                            child: MediaQuery.withClampedTextScaling(
                                maxScaleFactor: 1.25, child: _header())),
                        if (_busy) ...[
                          const ModalBarrier(
                              dismissible: false, color: Color(0x22000000)),
                          const Align(
                              alignment: Alignment.topCenter,
                              child: LinearProgressIndicator()),
                        ],
                      ])))),
          bottomNavigationBar: ColoredBox(
              color: Colors.white,
              child: Align(
                  heightFactor: 1,
                  alignment: Alignment.bottomCenter,
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: NavigationBar(
                          selectedIndex: _index,
                          onDestinationSelected: _busy ? null : go,
                          destinations: const [
                            NavigationDestination(
                                icon: Icon(Icons.location_on_outlined),
                                selectedIcon: Icon(Icons.location_on),
                                label: 'Explore'),
                            NavigationDestination(
                                icon: Icon(Icons.photo_camera_outlined),
                                selectedIcon: Icon(Icons.photo_camera),
                                label: 'Report'),
                            NavigationDestination(
                                icon: Icon(Icons.forum_outlined),
                                selectedIcon: Icon(Icons.forum),
                                label: 'My work'),
                            NavigationDestination(
                                icon: Icon(Icons.emoji_events_outlined),
                                selectedIcon: Icon(Icons.emoji_events),
                                label: 'Rewards'),
                          ])))),
        ),
      );
}
