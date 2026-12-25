import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/store.dart';
import '../../core/streak.dart';
import '../../core/theme.dart';
import '../../core/volunteer_avatar.dart';

part 'comparison.dart';

const _green = Color(0xff008b40);
const _mint = AppColors.mint;

String _name(String user) => user == 'muiz' ? 'Muiz' : 'Sara';

class CirclePage extends StatelessWidget {
  const CirclePage({super.key, required this.store, required this.go});

  final Store store;
  final ValueChanged<int> go;

  void _team(BuildContext context, {String? person}) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => _TeamSheet(store: store, go: go, person: person),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final me = store.userId;
          final other = me == 'muiz' ? 'sara' : 'muiz';
          final sites = store.reports
              .where((r) =>
                  r['status'] == 'verified' &&
                  (r['members'] as List).contains(me) &&
                  r['photo'] != '' &&
                  r['after'] != '')
              .toList();
          return ListView(
            key: ValueKey(me),
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 16),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(children: [
                  Expanded(
                    child: Text('My Circle',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                                fontSize: 36,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.6)),
                  ),
                  IconButton.filled(
                    tooltip: 'Invite to my team',
                    onPressed: () => _team(context),
                    style: IconButton.styleFrom(
                        minimumSize: const Size.square(50),
                        backgroundColor: _mint,
                        foregroundColor: const Color(0xff005529)),
                    icon: const Icon(Icons.person_add_alt_1_outlined, size: 28),
                  ),
                ]),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(children: [
                  for (final user in [me, other]) ...[
                    InkWell(
                      onTap: () => _team(context, person: user),
                      borderRadius: BorderRadius.circular(30),
                      child: Column(children: [
                        _Portrait(user: user, diameter: 82),
                        const SizedBox(height: 2),
                        Text(user == me ? 'You' : _name(user),
                            style: Theme.of(context).textTheme.titleMedium),
                      ]),
                    ),
                    const SizedBox(width: 12),
                  ],
                  const Expanded(
                    child: Column(children: [
                      Icon(Icons.lock_outline_rounded, size: 20, color: _green),
                      SizedBox(height: 4),
                      Text('Private demo',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 14),
              _Week(store: store),
              if (sites.isEmpty)
                _Comparison(
                  key: ValueKey(('sample', me)),
                  user: other,
                  onMission: () => go(2),
                )
              else
                for (final site in sites)
                  _Comparison(
                    key: ValueKey((me, site['id'], site['createdAt'])),
                    user: site['lead'] as String,
                    site: site,
                    xp: store.bags
                        .where((b) =>
                            b['reportId'] == site['id'] &&
                            b['status'] == 'weighed' &&
                            b['owner'] == me)
                        .fold<int>(0, (sum, b) => sum + (b['xp'] as int)),
                    onMission: () {
                      store.focusMission(site['id'] as String);
                      go(2);
                    },
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _Portrait extends StatelessWidget {
  const _Portrait({required this.user, required this.diameter});

  final String user;
  final double diameter;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _green, width: diameter > 60 ? 3 : 1.5)),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: VolunteerAvatar(userId: user, size: diameter - 10),
        ),
      );
}

class _Week extends StatelessWidget {
  const _Week({required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final active = store.activeDays;
    final today = store.today;
    return Material(
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        decoration: const BoxDecoration(
          gradient: RadialGradient(radius: 1.6, colors: [
            Color(0xfff1ffad),
            Color(0xffdefd65),
          ]),
        ),
        child: InkWell(
          onTap: () => showStreak(context, store),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
            child: Row(children: [
              Image.asset('lib/core/art/fire.png',
                  cacheWidth: 216,
                  width: 74,
                  height: 70,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true),
              Container(
                  width: 1.5,
                  height: 58,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: const Color(0xff9ece2b)),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('${store.streak}-day streak',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontSize: 25)),
                    const SizedBox(height: 8),
                    Row(children: [
                      for (int day = today - 6; day <= today; day++)
                        Expanded(
                            child:
                                _Day(day: day, filled: active.contains(day))),
                    ]),
                  ])),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.filled});
  final int day;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.fromMillisecondsSinceEpoch(
        day * Duration.millisecondsPerDay,
        isUtc: true);
    return Semantics(
      label:
          "${MaterialLocalizations.of(context).formatMediumDate(date)}, ${filled ? 'verified' : 'no activity'}",
      excludeSemantics: true,
      child: Center(
          child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        constraints: const BoxConstraints(maxHeight: 26, maxWidth: 26),
        decoration: BoxDecoration(
          color: filled ? _green : const Color(0x55ffffff),
          shape: BoxShape.circle,
          border: Border.all(color: filled ? _green : const Color(0xff9ac74d)),
        ),
        child: AspectRatio(
            aspectRatio: 1,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: filled
                  ? const Icon(Icons.check_rounded,
                      color: Colors.white, size: 19)
                  : Text('MTWTFSS'[date.weekday - 1],
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700)),
            )),
      )),
    );
  }
}

class _TeamSheet extends StatefulWidget {
  const _TeamSheet({required this.store, required this.go, this.person});
  final Store store;
  final ValueChanged<int> go;
  final String? person;

  @override
  State<_TeamSheet> createState() => _TeamSheetState();
}

class _TeamSheetState extends State<_TeamSheet> {
  bool _busy = false;
  String? _feedback;

  Future<void> _invite(String id) async {
    if (_busy) return;
    setState(() => _busy = true);
    final invitation =
        'Join my adult cleanup demo. Open Missions, select ${id.toUpperCase()}, '
        'check the site and drop-off, then tap Join team.';
    try {
      await Clipboard.setData(ClipboardData(text: invitation));
      _feedback = 'Invite copied. Share it only with your demo partner.';
    } catch (_) {
      _feedback = 'Copy unavailable. Select the invitation below.\n$invitation';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _open([String? id]) {
    if (id != null) widget.store.focusMission(id);
    Navigator.pop(context);
    widget.go(2);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final person = widget.person;
    final invite = person == null;
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final me = store.userId;
          final other = me == 'muiz' ? 'sara' : 'muiz';
          final sites = store.reports.where((r) {
            final members = r['members'] as List;
            if (!members.contains(me)) return false;
            if (!invite) return members.contains(person);
            return r['status'] == 'claimed' &&
                !members.contains(other) &&
                !store.isStopped(r['id'] as String);
          });
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    _Portrait(user: person ?? other, diameter: 60),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(
                            invite
                                ? 'Invite ${_name(other)}'
                                : person == me
                                    ? 'My missions'
                                    : 'Shared with ${_name(person)}',
                            style: text.titleLarge)),
                  ]),
                  const SizedBox(height: 12),
                  if (sites.isEmpty) ...[
                    Text(invite
                        ? 'Claim a mission first. Teams that already include both adults need no invite.'
                        : 'No missions here yet. Join a team to get started.'),
                    const SizedBox(height: 16),
                    FilledButton(
                        onPressed: _open, child: const Text('Browse missions')),
                  ] else ...[
                    if (invite)
                      const Text(
                          'Copy a private invitation for a mission. Nothing is sent automatically.'),
                    for (final site in sites)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(site['title'] as String),
                        subtitle: Text(invite ? 'Copy invite' : 'View mission'),
                        trailing: Icon(invite
                            ? Icons.copy_rounded
                            : Icons.chevron_right_rounded),
                        onTap: _busy
                            ? null
                            : () => invite
                                ? _invite(site['id'])
                                : _open(site['id']),
                      ),
                    if (_feedback != null)
                      Semantics(
                          liveRegion: true, child: SelectableText(_feedback!)),
                  ],
                ]),
          );
        });
  }
}
