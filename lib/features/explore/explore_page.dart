import 'package:flutter/material.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/venue_map.dart';

part 'places.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key, required this.store, required this.go});
  final Store store;
  final ValueChanged<int> go;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final _camera = TransformationController();
  Store get store => widget.store;
  bool _pausing = false;
  String? _error;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  Future<void> _pause() async {
    if (_pausing || store.hot) return;
    setState(() {
      _pausing = true;
      _error = null;
    });
    try {
      await store.setHot(true);
    } on StateError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _pausing = false);
    }
  }

  void _resources([_Place? place]) {
    showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => SafeArea(
                child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(place?.label ?? 'Water and shade',
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    Text(
                        'Demo data · ${store.hot ? "14:00" : "08:00"} PKT · No live availability'),
                    for (final item in place == null ? _places : [place])
                      _ResourceCard(item, hot: store.hot),
                    if (place != null)
                      TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _resources();
                          },
                          child: const Text('All cooling points')),
                    FilledButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Back to map')),
                  ]),
            )));
  }

  void _details(String id) {
    showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        useSafeArea: true,
        isScrollControlled: true,
        builder: (ctx) => ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              final r = store.reports.where((r) => r['id'] == id).firstOrNull;
              if (r == null)
                return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Mission no longer available.'));
              final status = _status(r, store);
              return SafeArea(
                  child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(r['title'],
                                style:
                                    Theme.of(context).textTheme.headlineSmall),
                            const SizedBox(height: 8),
                            Text(status.$1,
                                style: TextStyle(
                                    color: status.$2,
                                    fontWeight: FontWeight.w800)),
                            if (r['note'] != '')
                              Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Text(r['note'])),
                            const SizedBox(height: 12),
                            Text(
                                'Report ${id.toUpperCase()} · ${_inVenue(r) ? "Sample map area" : "Outside the sample map"}'),
                            if (store.hot)
                              const Text(
                                  'Demo heat alert · Postpone outdoor work.'),
                            const SizedBox(height: 22),
                            FilledButton.icon(
                                onPressed: () {
                                  store.focusMission(id);
                                  Navigator.pop(ctx);
                                  widget.go(2);
                                },
                                icon: const Icon(Icons.arrow_forward),
                                iconAlignment: IconAlignment.end,
                                label: const Text('Open in My work')),
                          ])));
            }));
  }

  Future<void> _search() async {
    final result = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => _Nearby(store: store),
    );
    if (!mounted) return;
    if (result is String) _details(result);
    if (result is _Place) _resources(result);
  }

  Widget _weather() {
    final hot = store.hot;
    return Material(
        elevation: 3,
        shadowColor: Colors.black26,
        borderRadius: BorderRadius.circular(23),
        color: hot ? const Color(0xfffff0e8) : Colors.white,
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(children: [
              CircleAvatar(
                  backgroundColor:
                      hot ? const Color(0xffffdcc5) : const Color(0xffddf7ff),
                  radius: 19,
                  child: Icon(
                      hot ? Icons.wb_sunny_rounded : Icons.wb_twilight_rounded,
                      color: hot ? const Color(0xffe94d16) : AppColors.blue)),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(
                        hot
                            ? 'Heat warning · 39°C'
                            : 'No heat alert · 08:00 PKT',
                        style: TextStyle(
                            fontSize: 16,
                            height: 1.25,
                            fontWeight: FontWeight.w900,
                            color: hot ? AppColors.alert : AppColors.ink)),
                    Text(hot ? 'Postpone outdoor work' : 'Cool morning demo',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                    if (_error != null)
                      Text(_error!,
                          style: const TextStyle(color: AppColors.alert)),
                  ])),
              if (hot)
                const Text('Demo\n14:00 PKT',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                        color: AppColors.alert,
                        fontWeight: FontWeight.bold,
                        fontSize: 11))
              else
                TextButton(
                    onPressed: _pausing ? null : _pause,
                    style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4)),
                    child: Text(_pausing ? 'Saving…' : 'Pause for heat')),
            ])));
  }

  Widget _map(double width, double height) {
    final inView = store.reports.where(_inVenue).toList();
    // Keep place labels readable when two pins share a patch of the diagram.
    final clusters = <Offset, List<Map<String, dynamic>>>{};
    for (final r in inView) {
      final point = Offset(
        width * (.30 + (r['lng'] - 67.045) * 100),
        height * (.665 - (r['lat'] - 24.943) * 160),
      );
      final key =
          clusters.keys.where((k) => (k - point).distance < 70).firstOrNull;
      (clusters[key ?? point] ??= []).add(r);
    }
    return InteractiveViewer(
        key: const ValueKey('venue-viewer'),
        transformationController: _camera,
        boundaryMargin: const EdgeInsets.all(100),
        minScale: 1,
        maxScale: 3,
        panEnabled: true,
        child: Stack(clipBehavior: Clip.none, children: [
          const Positioned.fill(
              left: -100,
              right: -100,
              top: -100,
              bottom: -100,
              child: VenueMap()),
          if (height >= 550 &&
              MediaQuery.textScalerOf(context).scale(16) <= 20) ...[
            for (final e in clusters.entries)
              Positioned(
                  left: e.key.dx - 54,
                  top: e.key.dy - 40,
                  width: 108,
                  child: _MapMarker(
                    label: e.value.length == 1
                        ? e.value.first['title']
                        : '${e.value.length} missions',
                    icon: _status(e.value.first, store).$3,
                    color: const Color(0xff8451ee),
                    onTap: () => e.value.length == 1
                        ? _details(e.value.first['id'])
                        : _search(),
                  )),
            Positioned(
                left: width * .52 - 42,
                top: height * .495 - 54,
                width: 84,
                child: Semantics(
                    label: 'Demo avatar · No live tracking',
                    button: true,
                    child: GestureDetector(
                        onTap: () => widget.go(2),
                        child: Column(children: [
                          DecoratedBox(
                              decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                        color: Color(0x500D8AFF),
                                        blurRadius: 25,
                                        spreadRadius: 10)
                                  ]),
                              child: Image.asset(
                                  'lib/core/avatars/${store.userId}.png',
                                  height: 94,
                                  cacheHeight: 300,
                                  excludeFromSemantics: true)),
                          _MapLabel(store.userId == 'muiz' ? 'Muiz' : 'Sara'),
                        ])))),
            for (final p in _places)
              Positioned(
                  left: width * (p == _places.first ? .21 : .79) - 50,
                  top: height * (p == _places.first ? .355 : .37) - 20,
                  width: 100,
                  child: _MapMarker(
                      label: p.label,
                      icon: p.icon,
                      color: p.color,
                      onTap: () => _resources(p))),
          ],
        ]));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: store,
      builder: (context, _) => LayoutBuilder(builder: (context, bounds) {
            final large = MediaQuery.textScalerOf(context).scale(16) > 20;
            final small = bounds.maxHeight < 550 || large;
            return Stack(fit: StackFit.expand, children: [
              _map(bounds.maxWidth, bounds.maxHeight),
              if (small)
                Positioned.fill(
                    top: 66,
                    child: SingleChildScrollView(
                        padding: const EdgeInsets.all(12),
                        child: Column(children: [
                          _weather(),
                          const SizedBox(height: 12),
                          Material(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              child: Column(children: [
                                for (final p in _places)
                                  ListTile(
                                      onTap: () => _resources(p),
                                      leading: Icon(p.icon, color: p.color),
                                      title: Text(p.label),
                                      subtitle:
                                          Text('${p.name} · ${p.distance}')),
                                ListTile(
                                    onTap: _search,
                                    leading: const Icon(Icons.search),
                                    title: const Text('Explore Karachi')),
                                for (final r in store.reports)
                                  _MissionRow(r, store,
                                      onTap: () => _details(r['id'])),
                                TextButton(
                                    onPressed: () => widget.go(1),
                                    child: const Text('Report a site')),
                              ])),
                        ])))
              else ...[
                Positioned(top: 68, left: 14, right: 14, child: _weather()),
                Positioned(
                    right: 14,
                    bottom: 154,
                    child: Column(children: [
                      _round(Icons.search, 'Search places', _search),
                      const SizedBox(height: 8),
                      _round(Icons.my_location_rounded, 'Recenter sample map',
                          () => _camera.value = Matrix4.identity()),
                    ])),
                Positioned(
                    left: 12,
                    bottom: 150,
                    child: IgnorePointer(
                        child: _MapLabel('Sample map · Demo data'))),
                Positioned(left: 0, right: 0, bottom: 0, child: _tray()),
              ]
            ]);
          }));

  Widget _round(IconData icon, String tip, VoidCallback action) => Material(
      shape: const CircleBorder(),
      elevation: 3,
      shadowColor: Colors.black38,
      color: Colors.white,
      child: IconButton(
          tooltip: tip, onPressed: action, icon: Icon(icon, size: 25)));

  Widget _tray() => GestureDetector(
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) < -50) _search();
      },
      child: Material(
          color: Colors.white,
          elevation: 9,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
              child: Column(children: [
                Center(
                    child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                            color: const Color(0xffdadce1),
                            borderRadius: BorderRadius.circular(8)))),
                Row(children: [
                  Expanded(
                      child: InkWell(
                          onTap: _search,
                          borderRadius: BorderRadius.circular(20),
                          child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 12),
                              child: Row(children: [
                                const Expanded(
                                    child: Text('Explore Karachi',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: -.6))),
                                const Icon(Icons.keyboard_arrow_up_rounded),
                              ])))),
                  IconButton(
                      tooltip: 'Water and shade',
                      onPressed: () => _resources(),
                      icon: const Icon(Icons.water_drop_outlined,
                          color: AppColors.blue)),
                  IconButton.filled(
                      tooltip: 'Report a site',
                      style: IconButton.styleFrom(
                          backgroundColor: AppColors.saffron,
                          foregroundColor: AppColors.ink),
                      onPressed: () => widget.go(1),
                      icon: const Icon(Icons.add_a_photo_outlined)),
                ]),
                if (store.reports.isEmpty)
                  ListTile(
                      title: const Text('No missions yet'),
                      onTap: () => widget.go(1))
                else
                  _MissionRow(store.reports.first, store,
                      onTap: () => _details(store.reports.first['id'])),
              ]))));
}

class _MapLabel extends StatelessWidget {
  const _MapLabel(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Material(
      elevation: 2,
      shadowColor: Colors.black45,
      shape: const StadiumBorder(),
      color: Colors.white,
      child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
          child: Text(title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 11.5, fontWeight: FontWeight.w800, height: 1.2))));
}

class _MapMarker extends StatelessWidget {
  const _MapMarker(
      {required this.label,
      required this.icon,
      required this.color,
      required this.onTap});
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
      button: true,
      child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Column(children: [
            Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                          color: color.withAlpha(85),
                          blurRadius: 16,
                          spreadRadius: 5),
                      const BoxShadow(
                          color: Colors.black26,
                          blurRadius: 4,
                          offset: Offset(0, 2))
                    ]),
                child: Icon(icon, color: Colors.white, size: 25)),
            const SizedBox(height: 3),
            _MapLabel(label),
          ])));
}
