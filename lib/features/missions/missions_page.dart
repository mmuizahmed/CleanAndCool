import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/evidence.dart';
import '../../core/store.dart';
import '../../core/streak.dart';
import '../../core/theme.dart';
import '../../core/venue_map.dart';
import '../../core/volunteer_avatar.dart';
import '../recheck/recheck_card.dart';

part 'mission_details.dart';
part 'mission_result.dart';

typedef _Report = Map<String, dynamic>;
typedef _PickPhoto = Future<String?> Function(ImageSource source);

class MissionsPage extends StatelessWidget {
  const MissionsPage({
    super.key,
    required this.store,
    required this.go,
    this.pickPhoto = pickEvidence,
    this.openCircle,
  });

  final Store store;
  final ValueChanged<int> go;
  final VoidCallback? openCircle;
  final _PickPhoto pickPhoto;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final reports = store.reports;
        final selected = reports
                .where((r) => r['id'] == store.focusedMissionId)
                .firstOrNull ??
            reports.firstOrNull;
        return Material(
          color: Colors.white,
          child: ListView(
            key: ValueKey(
                (store.userId, selected?['id'], selected?['createdAt'])),
            padding: const EdgeInsets.only(bottom: 18),
            children: [
              if (selected == null)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Missions',
                            style: Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 16),
                        const Text(
                            'No missions yet. Report a site to start a review.'),
                        const SizedBox(height: 16),
                        FilledButton(
                            onPressed: () => go(1),
                            child: const Text('Report a site')),
                      ]),
                )
              else ...[
                _Mission(
                  store: store,
                  go: go,
                  pickPhoto: pickPhoto,
                  openCircle: openCircle,
                  report: selected,
                ),
                if (reports.length > 1) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                    child: Text('Other missions',
                        style: Theme.of(context).textTheme.titleLarge),
                  ),
                  for (final r in reports)
                    if (r != selected)
                      ListTile(
                        leading: ClipOval(
                          child: SizedBox.square(
                            dimension: 48,
                            child: r['photo'] == ''
                                ? _garden()
                                : _photo(r['photo'], 'Report photo'),
                          ),
                        ),
                        title: Text(r['title'],
                            maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                            '${r['id'].toUpperCase()} · ${_status(store, r).$1}'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => store.focusMission(r['id']),
                      ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

Widget _garden() => Image.asset(
      'lib/core/art/garden.png',
      fit: BoxFit.cover,
      alignment: const Alignment(0, .25),
      semanticLabel: 'Illustrative demo garden',
      errorBuilder: (_, __, ___) => const VenueMap(),
    );

const _leaf = Color(0xff006f21);
const _fresh = Color(0xffdcfbea);
const _gold = Color(0xffffefc4);
(String, IconData) _status(Store store, _Report report) {
  if (store.isStopped(report['id'])) {
    return ('Work stopped', Icons.report_outlined);
  }
  return switch (report['status']) {
    'pending' => ('Pending review', Icons.schedule_rounded),
    'open' => ('Approved', Icons.check_circle_rounded),
    'referred' => ('Referred', Icons.shield_outlined),
    'submitted' => ('Done · awaiting review', Icons.fact_check_outlined),
    'verified' => ('Site verified', Icons.verified_rounded),
    'claimed' => ('Claimed', Icons.group_outlined),
    _ => ('Unavailable', Icons.help_outline_rounded),
  };
}

String _name(String id) => id == 'muiz' ? 'Muiz' : 'Sara';

class _Mission extends StatefulWidget {
  const _Mission({
    required this.store,
    required this.go,
    required this.pickPhoto,
    required this.openCircle,
    required this.report,
  });

  final Store store;
  final ValueChanged<int> go;
  final VoidCallback? openCircle;
  final _PickPhoto pickPhoto;
  final _Report report;

  @override
  State<_Mission> createState() => _MissionState();
}

class _MissionState extends State<_Mission> with AutomaticKeepAliveClientMixin {
  Store get store => widget.store;
  _Report get report => widget.report;
  String get id => report['id'];
  bool _busy = false;
  bool _sheetOpen = false;
  String? _error;
  String? _after;
  bool _copied = false;
  bool _proof = false;
  bool _celebrate = true;

  @override
  bool get wantKeepAlive => true;

  Future<void> _run(Future<void> Function() operation) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await operation();
    } on StateError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not finish. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sheet(_Mode mode) async {
    if (_sheetOpen || _busy) return;
    _sheetOpen = true;
    final status = report['status'];
    final user = store.userId;
    final choice = await showModalBottomSheet<_Choice>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (_) => _MissionSheet(
        mode: mode,
        id: id,
        store: store,
        user: user,
        status: status,
      ),
    ).whenComplete(() => _sheetOpen = false);
    if (choice == null || !mounted) return;
    await _run(() {
      if (store.userId != user || report['status'] != status) {
        throw StateError('Mission changed. Check the details and try again.');
      }
      return switch (choice) {
        _Choice.approve => store.review(id, true),
        _Choice.refer => store.review(id, false),
        _Choice.verify => store.verifySite(id),
        _Choice.heat => store.setHot(true),
        _Choice.risk => store.stopWork(id),
      };
    });
    if (choice == _Choice.verify) _scrollTop();
  }

  Future<void> _pick(ImageSource source) => _run(() async {
        final image = await widget.pickPhoto(source);
        if (!mounted || image == null) return;
        if (report['status'] != 'claimed' ||
            report['lead'] != store.userId ||
            store.hot ||
            store.isStopped(id)) {
          throw StateError('Work paused or changed. No photo added.');
        }
        if (image.trim().isEmpty)
          throw StateError('Choose a valid after photo.');
        setState(() {
          _after = image;
          _proof = true;
        });
        _scrollTop();
      });

  void _bags() {
    store.focusMission(id);
    widget.go(3);
  }

  Future<void> _recheck() async {
    if (_sheetOpen || _busy) return;
    _sheetOpen = true;
    final siteId = id;
    final reviewer = store.userId;
    final createdAt = report['createdAt'] as String;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RecheckCard(
          store: store,
          reportId: siteId,
          lastCheck: store.recheck(siteId),
          onSave: (outcome, count) => store.saveRecheck(siteId, outcome, count,
              reviewer: reviewer, createdAt: createdAt)),
    ).whenComplete(() => _sheetOpen = false);
  }

  Future<void> _invite() => _run(() async {
        await Clipboard.setData(
          ClipboardData(
            text:
                'Join my Clean & Cool demo. Open Missions, select mission ${id.toUpperCase()} and tap Join team after your checks.',
          ),
        );
        if (mounted) setState(() => _copied = true);
      });

  List<String> get members => report['members'];
  bool get lead => report['lead'] == store.userId;
  bool get mine => members.contains(store.userId);

  String? get bagCode => store.bags
      .where((b) => b['owner'] == store.userId && b['reportId'] == id)
      .lastOrNull?['code'];

  void _scrollTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.of(context).position.jumpTo(0);
    });
  }

  bool get park =>
      report['photo'] == '' && report['title'] == 'Frere Hall Garden';

  Widget _cover() {
    return Stack(fit: StackFit.expand, children: [
      if (report['photo'] != '')
        _photo(report['photo'], 'Before photo')
      else
        _garden(),
      Positioned(
          top: 12,
          left: 14,
          right: 14,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _circleButton('Back to map', Icons.arrow_back_ios_new_rounded,
                  () => widget.go(0)),
              _circleButton('Mission details', Icons.info_outline_rounded,
                  () => _sheet(_Mode.details)),
            ],
          )),
    ]);
  }

  Widget _team() {
    final people = members.isEmpty ? const ['muiz', 'sara'] : members;
    final invite = !store.hot &&
        !store.isStopped(id) &&
        members.length < 2 &&
        (report['status'] == 'open' || (report['status'] == 'claimed' && mine));
    return Row(children: [
      SizedBox(
        width: 46.0 + (people.length - 1) * 32,
        height: 46,
        child: Stack(children: [
          for (final (i, user) in people.indexed)
            Positioned(
                left: i * 32.0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(width: 2, color: _leaf)),
                  child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: VolunteerAvatar(userId: user, size: 38)),
                )),
        ]),
      ),
      const SizedBox(width: 10),
      Expanded(
          child: Text(
        members.isEmpty
            ? 'Demo volunteers'
            : '${members.length} joined · ${lead ? 'You lead' : '${_name(report['lead'])} leads'}',
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      )),
      if (invite)
        OutlinedButton(
          onPressed: _busy ? null : _invite,
          style: OutlinedButton.styleFrom(
            textStyle: Theme.of(context).textTheme.titleMedium,
            side: const BorderSide(color: _leaf, width: 2),
            padding: const EdgeInsets.symmetric(horizontal: 14),
          ),
          child: Text(_copied ? 'Copied' : 'Invite +'),
        ),
    ]);
  }

  Widget _summary() {
    final (status, _) = _status(store, report);
    final type = Theme.of(context).textTheme;
    final parkTag = park && status == 'Approved';
    final location = park
        ? 'Karachi  ·  350 m away  ·  Demo'
        : id == 'r1'
            ? 'North Nazimabad  ·  Demo'
            : 'Confirmed pin  ·  ${id.toUpperCase()}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            Semantics(
                liveRegion: true,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                      color: switch (report['status']) {
                        'referred' => const Color(0xffffe2d9),
                        'pending' || 'submitted' => _gold,
                        _ =>
                          store.isStopped(id) ? _gold : const Color(0xff81ee99),
                      },
                      shape: const StadiumBorder()),
                  child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      child: Text(parkTag ? 'PARK CLEANUP' : status,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w900))),
                )),
            Row(mainAxisSize: MainAxisSize.min, children: [
              _art('coin', 28, Icons.monetization_on_rounded),
              const SizedBox(width: 5),
              const Flexible(
                  child: Text('XP by weight',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w900))),
            ]),
          ]),
      const SizedBox(height: 8),
      Text(report['title'],
          style: type.headlineSmall
              ?.copyWith(fontSize: 32, height: 1.06, letterSpacing: -1)),
      const SizedBox(height: 6),
      Row(children: [
        const Icon(Icons.location_on_rounded, size: 22),
        const SizedBox(width: 6),
        Expanded(
            child: Text(location,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600))),
      ]),
      if (members.isNotEmpty || status == 'Approved') ...[
        const SizedBox(height: 12),
        _team(),
      ],
      const SizedBox(height: 12),
    ]);
  }

  Widget _safety() {
    final water = park
        ? 'Water 80 m'
        : id == 'r1'
            ? 'Water 60 m'
            : 'Water';
    final shade = park
        ? 'Shade 30 m'
        : id == 'r1'
            ? 'Shade 110 m'
            : 'Shade';
    Widget resource(IconData icon, Color color, String label) => Expanded(
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(width: 6),
            Flexible(
                child: Text(label,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 15))),
          ]),
        );
    return Material(
      color: _fresh,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => widget.go(0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                resource(
                    Icons.water_drop_rounded, const Color(0xff008ddf), water),
                Container(width: 1, height: 22, color: const Color(0xff76af98)),
                resource(Icons.park_rounded, _leaf, shade),
              ])),
        ),
      ),
    );
  }

  Widget _heat() => Material(
        color: const Color(0xffffeae2),
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: () => widget.go(0),
          leading: const Icon(Icons.wb_sunny_rounded, color: AppColors.alert),
          title: const Text('Demo heat alert',
              style: TextStyle(
                  color: AppColors.alert, fontWeight: FontWeight.bold)),
          subtitle: const Text('Outdoor work paused. Find water and shade.'),
          trailing: const Icon(Icons.arrow_forward_rounded),
        ),
      );

  Widget _stop() => TextButton.icon(
        onPressed: _busy ? null : () => _sheet(_Mode.stop),
        style: TextButton.styleFrom(foregroundColor: AppColors.alert),
        icon: const Icon(Icons.stop_circle_outlined),
        label: const Text('Stop work'),
      );

  Widget _sources() => Wrap(
        alignment: WrapAlignment.spaceEvenly,
        children: [
          TextButton.icon(
            onPressed: _busy ? null : () => _pick(ImageSource.camera),
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(_after == null ? 'Camera' : 'Retake'),
          ),
          TextButton.icon(
            onPressed: _busy ? null : () => _pick(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Gallery'),
          ),
        ],
      );

  Widget _markDone() => FilledButton(
        onPressed: _busy || _after == null
            ? null
            : () => _run(() async {
                  await store.done(id, _after!);
                  _scrollTop();
                }),
        child: const Text('Mark done'),
      );

  Widget _comparison() => Padding(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            IconButton(
                tooltip: 'Back to mission',
                onPressed: () {
                  setState(() => _proof = false);
                  _scrollTop();
                },
                icon: const Icon(Icons.arrow_back_ios_new_rounded)),
            Expanded(
                child: Text('Cleanup proof',
                    style: Theme.of(context).textTheme.headlineSmall)),
          ]),
          Row(children: [
            const Icon(Icons.place_rounded),
            const SizedBox(width: 4),
            Expanded(
                child: Text(report['title'],
                    style: Theme.of(context).textTheme.titleLarge)),
          ]),
          const SizedBox(height: 14),
          if (report['photo'] != '')
            _proofFrame(report['photo'], 'Before')
          else
            const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Text('Demo site · no before photo')),
          _proofFrame(_after!, 'After'),
          _sources(),
          const Text('A reviewer checks the site. Only weighed bags earn XP.',
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          ..._feedback(),
          _markDone(),
          _stop(),
        ]),
      );

  List<Widget> _feedback() => [
        if (_error != null)
          Semantics(
              liveRegion: true,
              child: Text(_error!,
                  style: const TextStyle(color: AppColors.alert))),
        if (_busy) const LinearProgressIndicator(),
      ];

  List<Widget> _fieldActions() {
    final code = bagCode;
    final claim = report['status'] == 'open';
    return [
      _safety(),
      const SizedBox(height: 10),
      if (!store.hot && !mine)
        _Checklist(
          field: true,
          action: claim ? 'Claim mission' : 'Join team',
          onConfirm: _busy
              ? null
              : () => _run(() => claim ? store.claim(id) : store.join(id)),
        )
      else if (!store.hot) ...[
        const Text(
            'Get a bag for each person at the east desk before marking this done.'),
        const SizedBox(height: 8),
        if (code == null && _after == null)
          FilledButton.icon(
            onPressed: _busy ? null : _bags,
            icon: const Icon(Icons.shopping_bag_outlined),
            label: const Text('Get my bag'),
          )
        else
          OutlinedButton.icon(
            onPressed: _busy ? null : _bags,
            icon: const Icon(Icons.shopping_bag_outlined),
            label: Text(code == null ? 'Get my bag' : 'My bag · $code'),
          ),
        if (lead) ...[
          const SizedBox(height: 12),
          Text('After photo', style: Theme.of(context).textTheme.titleLarge),
          const Text('Use staged props only. Keep people out of frame.'),
          _sources(),
          if (_after == null)
            _markDone()
          else
            FilledButton(
                onPressed: () {
                  setState(() => _proof = true);
                  _scrollTop();
                },
                child: const Text('Compare photos')),
        ] else
          const Text('Only the lead can mark this mission done.'),
      ],
      _stop(),
    ];
  }

  Widget _teamResult() {
    final bags = store.bags.where((b) => b['reportId'] == id).toList();
    final weighed = bags.where((b) => b['status'] == 'weighed').toList();
    final grams = weighed.fold<int>(
      0,
      (sum, b) =>
          sum +
          (b['pet'] as int) +
          (b['aluminium'] as int) +
          (b['cardboard'] as int),
    );
    final kg =
        (grams / 1000).toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
    final outcome = [
      members.length == 1 ? '1 volunteer' : '${members.length} volunteers',
      if (bags.isEmpty)
        'No bags assigned'
      else
        '${weighed.length} of ${bags.length} weighed',
    ].join(' · ');
    return Semantics(
      liveRegion: true,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.mint,
          borderRadius: BorderRadius.circular(22),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Team result', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(outcome),
            if (weighed.isNotEmpty)
              Text(
                '$kg kg accepted',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            if (weighed.length < bags.length) const Text('Weighing pending'),
          ],
        ),
      ),
    );
  }

  List<Widget> _resultActions() => [
        if (mine) _teamResult(),
        const SizedBox(height: 10),
        if (bagCode != null)
          OutlinedButton(
              onPressed: _busy ? null : _bags,
              child: const Text('View my bag')),
        OutlinedButton.icon(
            onPressed: _recheck,
            icon: const Icon(Icons.pin_drop_outlined),
            label: Text(
                store.recheck(id) == null ? 'Site recheck' : 'View recheck')),
        if (mine && !_celebrate)
          TextButton(
            onPressed: () {
              setState(() => _celebrate = true);
              _scrollTop();
            },
            child: const Text('View completion'),
          ),
      ];

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final status = report['status'];
    final stopped = store.isStopped(id);
    if (status == 'verified' && mine && _celebrate) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _MissionResult(
          store: store,
          report: report,
          onDetails: () => _sheet(_Mode.details),
          onClose: () {
            setState(() => _celebrate = false);
            _scrollTop();
          },
          onMap: () => widget.go(0),
          openCircle: widget.openCircle,
        ),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (store.hot) _heat(),
                  ..._feedback(),
                  ..._resultActions(),
                ])),
      ]);
    }
    if (status == 'claimed' &&
        lead &&
        _proof &&
        _after != null &&
        !store.hot &&
        !stopped) {
      return _comparison();
    }
    final height = (MediaQuery.sizeOf(context).height * (store.hot ? .32 : .39))
        .clamp(194.0, 388.0);
    return Stack(children: [
      Positioned(
          top: 0, left: 0, right: 0, height: height + 36, child: _cover()),
      Padding(
        padding: EdgeInsets.only(top: height),
        child: Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _summary(),
                  ..._feedback(),
                  if (store.hot) ...[_heat(), const SizedBox(height: 10)],
                  if (stopped)
                    const Text(
                        'Work stopped. Speak to the organizer before any further action.')
                  else if (status == 'referred')
                    const Text(
                        'Leave this site to a professional. No volunteer work here.')
                  else if (status == 'open' || status == 'claimed')
                    ..._fieldActions()
                  else ...[
                    if (status == 'pending' || status == 'submitted')
                      FilledButton.icon(
                        onPressed: _busy ? null : () => _sheet(_Mode.review),
                        icon: const Icon(Icons.fact_check_outlined),
                        label: const Text('Demo reviewer'),
                      ),
                    if (status == 'submitted' && bagCode != null)
                      OutlinedButton(
                          onPressed: _busy ? null : _bags,
                          child: const Text('View my bag')),
                    if (status == 'verified') ..._resultActions(),
                    if (members.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const Text(
                          'Site evidence only. XP comes from weighed materials.'),
                    ],
                  ],
                ]),
          ),
        ),
      ),
    ]);
  }
}
