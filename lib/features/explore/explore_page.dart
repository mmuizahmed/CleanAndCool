import 'package:flutter/material.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import 'dart:convert';

part 'places.dart';
part 'park_pins.dart';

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
  List<_Place> get _places => store.parkDemo ? _parkPlaces : _cafePlaces;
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
                                'Report ${id.toUpperCase()} · ${_inVenue(r, store) ? "Sample map area" : "Outside the sample map"}'),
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
                                label: const Text('Open in Missions')),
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

  void _open(Map<String, dynamic> r) {
    store.focusMission(r['id']);
    widget.go(2);
  }

  Widget _weather() {
    final hot = store.hot;
    return Material(
        color: hot ? const Color(0xfffff4e4) : const Color(0xf5ffffff),
        elevation: 3,
        shadowColor: Colors.black38,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: hot ? () => _resources() : _pause,
            child: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 7, horizontal: 12),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(hot ? Icons.sunny : Icons.wb_twilight_rounded,
                      color: hot ? const Color(0xffe1520d) : AppColors.teal,
                      size: 23),
                  const SizedBox(width: 9),
                  Flexible(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                        Text(
                            hot
                                ? 'Heat warning · 39°C'
                                : 'No heat alert · 08:00 PKT',
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                height: 1.1,
                                color: hot ? AppColors.alert : AppColors.ink)),
                        Text(
                            hot
                                ? 'Postpone outdoor work'
                                : _pausing
                                    ? 'Saving…'
                                    : 'Pause for heat',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                                height: 1.3)),
                        if (_error != null)
                          Text(_error!,
                              style: const TextStyle(color: AppColors.alert))
                      ])),
                  const SizedBox(width: 9),
                  Text(hot ? 'Demo\n14:00 PKT' : 'Demo',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                          fontSize: 11,
                          height: 1.1,
                          fontWeight: FontWeight.w700)),
                ]))));
  }

  Widget _map(double w, double h) {
    final clusters = <Offset, List<Map<String, dynamic>>>{};
    for (final r in store.reports.where((r) => _inVenue(r, store))) {
      final point = Offset(
          w * (.72 + (r['lng'] - (store.parkDemo ? 67.033 : 67.045)) * 80),
          h * (.44 - (r['lat'] - (store.parkDemo ? 24.847 : 24.943)) * 120));
      final key =
          clusters.keys.where((k) => (k - point).distance < 70).firstOrNull;
      (clusters[key ?? point] ??= []).add(r);
    }
    return InteractiveViewer(
        key: const ValueKey('venue-viewer'),
        transformationController: _camera,
        minScale: 1,
        maxScale: 3,
        child: Stack(fit: StackFit.expand, children: [
          Image.asset('lib/core/art/park.png',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              excludeFromSemantics: true),
          if (h >= 570 && MediaQuery.textScalerOf(context).scale(16) <= 20) ...[
            Positioned(
                left: w * .51 - 72,
                top: h * .59 - 69,
                child: _Mascot(onTap: () => widget.go(4))),
            for (final e in clusters.entries)
              Positioned(
                  left: e.key.dx - 38,
                  top: e.key.dy - 50,
                  child: _Pin(
                      label: e.value.length == 1
                          ? e.value.first['title']
                          : '${e.value.length} missions',
                      kind: _Kind.bag,
                      onTap: () => e.value.length == 1
                          ? _open(e.value.first)
                          : _search())),
            Positioned(
                left: w * .19 - 31,
                top: h * .39 - 38,
                child: _Pin(
                    label: 'Water',
                    kind: _Kind.water,
                    onTap: () => _resources(_places.first))),
            Positioned(
                left: w * .874 - 31,
                top: h * .55 - 38,
                child: _Pin(
                    label: 'Shade',
                    kind: _Kind.shade,
                    onTap: () => _resources(_places.last))),
            Positioned(
                left: w * .21 - 27,
                top: h * .618 - 28,
                child: Tooltip(
                    message: 'All missions',
                    child: _Pin(
                        label: 'Mission list',
                        kind: _Kind.flag,
                        onTap: _search))),
          ]
        ]));
  }

  Widget _tray() {
    final r = store.reports.firstOrNull;
    final park = r?['id'] == 'r2' && r?['title'] == 'Frere Hall Garden';
    final preview = r?['photo'] as String? ?? '';
    final hasImage = preview.startsWith('/9j/');
    final title = r?['title'] ?? 'No missions yet';
    final status =
        r == null ? 'Report a site to start a mission' : _status(r, store).$1;
    return GestureDetector(
        onVerticalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) < -30) _search();
        },
        child: Material(
            color: Colors.white,
            elevation: 7,
            shadowColor: Colors.black54,
            borderRadius: BorderRadius.circular(28),
            child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 11),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InkWell(
                          onTap: _search,
                          child: Row(children: [
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  DecoratedBox(
                                      decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          gradient: const LinearGradient(
                                              colors: [
                                                Color(0xff98f5a0),
                                                Color(0xff4de878)
                                              ])),
                                      child: const Padding(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 11, vertical: 3),
                                          child: Text('NEARBY MISSION',
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  height: 1.14,
                                                  fontWeight:
                                                      FontWeight.w900)))),
                                  const SizedBox(height: 4),
                                  Text(title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 27,
                                          letterSpacing: -1,
                                          height: 1.12)),
                                  const SizedBox(height: 3),
                                  Text(
                                      park && r!['status'] == 'open'
                                          ? '350 m away   •   ${r['members'].length} joined'
                                          : status,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 15,
                                          height: 1.1,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xff394840))),
                                ])),
                            const SizedBox(width: 5),
                            ClipOval(
                                child: SizedBox.square(
                                    dimension: 76,
                                    child: hasImage
                                        ? _thumbnail(preview)
                                        : Image.asset('lib/core/art/garden.png',
                                            fit: BoxFit.cover,
                                            alignment: const Alignment(0, -.83),
                                            cacheWidth: 260,
                                            excludeFromSemantics: true))),
                          ])),
                      const SizedBox(height: 8),
                      FilledButton(
                          onPressed:
                              r == null ? () => widget.go(1) : () => _open(r),
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 46)),
                          child: Text(
                              r == null ? 'Report a site' : 'View mission')),
                    ]))));
  }

  Widget _thumbnail(String value) {
    try {
      return Image.memory(base64Decode(value),
          fit: BoxFit.cover,
          cacheWidth: 190,
          errorBuilder: (_, __, ___) => const Icon(Icons.place));
    } on FormatException {
      return const Icon(Icons.place);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: store,
      builder: (context, _) => LayoutBuilder(builder: (context, bounds) {
            final small = bounds.maxHeight < 570 ||
                MediaQuery.textScalerOf(context).scale(16) > 20;
            return Stack(fit: StackFit.expand, children: [
              _map(bounds.maxWidth, bounds.maxHeight),
              if (small)
                Positioned.fill(
                    top: 78,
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
                Positioned(
                    top: 83,
                    left: 14,
                    right: 72,
                    child: Align(
                        alignment: Alignment.centerLeft, child: _weather())),
                Positioned(
                    top: 83,
                    right: 13,
                    child: Material(
                        shape: const CircleBorder(),
                        elevation: 4,
                        color: Colors.white,
                        child: ValueListenableBuilder(
                            valueListenable: _camera,
                            builder: (ctx, matrix, _) {
                              final zoomed = matrix.getMaxScaleOnAxis() > 1.01;
                              return IconButton(
                                  tooltip: zoomed
                                      ? 'Recenter sample map'
                                      : 'Search places',
                                  onPressed: zoomed
                                      ? () => _camera.value = Matrix4.identity()
                                      : _search,
                                  icon: Icon(
                                      zoomed
                                          ? Icons.my_location
                                          : Icons.search_rounded,
                                      size: 26));
                            }))),
                Positioned(
                    left: 12,
                    bottom: 180,
                    child: IgnorePointer(
                        child: DecoratedBox(
                            decoration: BoxDecoration(
                                color: Colors.black.withAlpha(165),
                                borderRadius: BorderRadius.circular(18)),
                            child: const Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                child: Text('Demo map',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 11)))))),
                Positioned(left: 10, right: 10, bottom: 7, child: _tray()),
              ]
            ]);
          }));
}
