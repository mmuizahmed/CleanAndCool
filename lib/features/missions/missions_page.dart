import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/evidence.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/venue_map.dart';
import '../../core/volunteer_avatar.dart';
import '../recheck/recheck_card.dart';

part 'mission_details.dart';

typedef _Report = Map<String, dynamic>;
typedef _PickPhoto = Future<String?> Function(ImageSource source);

class MissionsPage extends StatelessWidget {
  const MissionsPage({
    super.key,
    required this.store,
    required this.go,
    this.pickPhoto = pickEvidence,
  });

  final Store store;
  final ValueChanged<int> go;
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
        final type = Theme.of(context).textTheme;
        return ListView(
          key: ValueKey((
            store.userId,
            selected?['id'],
            selected?['createdAt'],
          )),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Text('My work', style: type.headlineSmall),
            const SizedBox(height: 12),
            if (store.hot) ...[
              Material(
                color: const Color(0xffffeae2),
                borderRadius: BorderRadius.circular(24),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  onTap: () => go(0),
                  leading: const Icon(
                    Icons.wb_sunny_rounded,
                    color: AppColors.alert,
                  ),
                  title: const Text(
                    'Demo heat alert',
                    style: TextStyle(
                      color: AppColors.alert,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: const Text(
                    'Outdoor work paused. Find water and shade.',
                  ),
                  trailing: const Icon(Icons.arrow_forward_rounded),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (selected == null) ...[
              const Text('No missions yet. Report a site to start a review.'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => go(1),
                child: const Text('Report a site'),
              ),
            ] else ...[
              _Mission(
                store: store,
                go: go,
                pickPhoto: pickPhoto,
                report: selected,
              ),
              if (reports.length > 1) ...[
                const SizedBox(height: 24),
                Text('Other missions', style: type.titleLarge),
                const SizedBox(height: 8),
                for (final r in reports)
                  if (r != selected)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          leading: ClipOval(
                            child: SizedBox.square(
                              dimension: 48,
                              child: _photo(r['photo'], 'Report photo'),
                            ),
                          ),
                          title: Text(
                            r['title'],
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${r['id'].toUpperCase()} · ${_status(store, r).$1}',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => store.focusMission(r['id']),
                        ),
                      ),
                    ),
              ],
            ],
          ],
        );
      },
    );
  }
}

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
    required this.report,
  });

  final Store store;
  final ValueChanged<int> go;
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
        setState(() => _after = image);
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
                'Join my Clean & Cool demo. Open My work, select mission ${id.toUpperCase()} and tap Join team after your checks.',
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

  Widget _cover() {
    final hasPhoto = report['photo'] != '';
    return SizedBox(
      height: 142,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasPhoto)
            _photo(report['photo'], 'Before photo')
          else ...[
            const VenueMap(),
            const Center(
              child: CircleAvatar(
                radius: 25,
                backgroundColor: AppColors.ink,
                child: Icon(Icons.place_rounded, color: Colors.white, size: 30),
              ),
            ),
            const Positioned(
              left: 16,
              bottom: 12,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: Colors.white,
                  shape: StadiumBorder(),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Text(
                    'Sample map',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
          Positioned(
            top: 8,
            right: 8,
            child: IconButton.filled(
              tooltip: 'Mission details',
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.ink,
                minimumSize: const Size.square(48),
              ),
              icon: const Icon(Icons.info_outline_rounded),
              onPressed: _busy ? null : () => _sheet(_Mode.details),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summary() {
    final type = Theme.of(context).textTheme;
    final (status, icon) = _status(store, report);
    final team = [
      id.toUpperCase(),
      if (members.isNotEmpty) ...[
        lead ? 'You lead' : '${_name(report['lead'])} leads',
        if (!lead && mine) 'You joined',
        if (lead && members.length > 1)
          '${_name(members.firstWhere((id) => id != store.userId))} joined',
      ] else if (report['status'] == 'open')
        'East desk drop-off',
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: store.isStopped(id) ? AppColors.alert : AppColors.ink,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  status,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(report['title'], style: type.titleLarge),
        const SizedBox(height: 6),
        Row(
          children: [
            if (members.isNotEmpty) ...[
              SizedBox(
                width: 34 + 24.0 * (members.length - 1),
                height: 34,
                child: Stack(
                  children: [
                    for (final (index, user) in members.indexed)
                      Positioned(
                        left: index * 24.0,
                        child: VolunteerAvatar(userId: user, size: 34),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                team,
                style: type.bodyMedium?.copyWith(color: AppColors.muted),
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _evidence() => [
        const Divider(),
        Text('After photo', style: Theme.of(context).textTheme.titleLarge),
        const Text('Use staged props only. Keep people out of frame.'),
        if (_after != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                  height: 144, child: _photo(_after!, 'After preview')),
            ),
          ),
        Wrap(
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
        ),
        FilledButton(
          onPressed: _busy || _after == null
              ? null
              : () => _run(() => store.done(id, _after!)),
          child: const Text('Mark done'),
        ),
      ];

  List<Widget> _fieldActions() {
    final code = bagCode;
    final claim = report['status'] == 'open';
    return [
      if (store.hot)
        const Text('Postpone outdoor work until the demo alert ends.')
      else if (!mine)
        _Checklist(
          action: claim ? 'Claim mission' : 'Join team',
          onConfirm: _busy
              ? null
              : () => _run(() => claim ? store.claim(id) : store.join(id)),
        )
      else ...[
        const Text(
          'Get a bag for each person at the east desk before the lead marks this done.',
        ),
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
        if (members.length == 1)
          TextButton.icon(
            onPressed: _busy ? null : _invite,
            icon: const Icon(Icons.person_add_alt_rounded),
            label: Text(_copied ? 'Invite copied' : 'Copy team invite'),
          ),
        if (lead)
          ..._evidence()
        else
          const Text('Only the lead can mark this mission done.'),
      ],
      TextButton.icon(
        onPressed: _busy ? null : () => _sheet(_Mode.stop),
        style: TextButton.styleFrom(foregroundColor: AppColors.alert),
        icon: const Icon(Icons.stop_circle_outlined),
        label: const Text('Stop work'),
      ),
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

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final status = report['status'];
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cover(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _summary(),
                const SizedBox(height: 16),
                if (_error != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppColors.alert),
                    ),
                  ),
                if (_busy) const LinearProgressIndicator(),
                if (store.isStopped(id))
                  const Text(
                    'Work stopped. Speak to the organizer before any further action.',
                  )
                else if (status == 'referred')
                  const Text(
                    'Leave this site to a professional. No volunteer work here.',
                  )
                else if (status == 'open' || status == 'claimed')
                  ..._fieldActions()
                else ...[
                  if (status == 'pending' || status == 'submitted')
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _sheet(_Mode.review),
                      icon: const Icon(Icons.fact_check_outlined),
                      label: const Text('Demo reviewer'),
                    ),
                  if (status == 'verified' && mine) _teamResult(),
                  if (status == 'verified')
                    OutlinedButton.icon(
                        onPressed: _recheck,
                        icon: const Icon(Icons.pin_drop_outlined),
                        label: Text(store.recheck(id) == null
                            ? 'Site recheck'
                            : 'View recheck')),
                  if (members.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Site evidence only. XP comes from weighed materials.',
                    ),
                    if (bagCode != null)
                      OutlinedButton(
                        onPressed: _busy ? null : _bags,
                        child: const Text('View my bag'),
                      ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
