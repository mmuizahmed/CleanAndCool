part of 'rewards_page.dart';

class _MyBags extends StatefulWidget {
  const _MyBags({required this.store, required this.go});
  final Store store;
  final ValueChanged<int> go;

  @override
  State<_MyBags> createState() => _MyBagsState();
}

class _MyBagsState extends State<_MyBags> {
  final _code = TextEditingController();
  late String? _missionId = widget.store.focusedMissionId;
  String? _selected;
  String? _error;
  bool _adding = false;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _issue(String missionId) async {
    if (_busy || (_selected != null && !_adding)) return;
    final tag = _tag(_code);
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.store.issue(missionId, tag);
      if (!mounted) return;
      _selected = tag;
      _adding = false;
      _code.clear();
      Scrollable.of(context).position.jumpTo(0);
    } on StateError catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Could not save this bag. Check your tags before retrying.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final missions = store.reports
        .where(
          (r) =>
              r['status'] == 'claimed' &&
              (r['members'] as List).contains(store.userId),
        )
        .toList();
    final bags =
        store.bags.reversed.where((b) => b['owner'] == store.userId).toList();
    final focused = missions.where((r) => r['id'] == _missionId).firstOrNull;
    final site = focused ?? missions.firstOrNull;
    final preferredBag =
        bags.where((b) => b['reportId'] == _missionId).firstOrNull;
    final needsTag =
        focused != null && preferredBag == null && _selected == null;
    final text = Theme.of(context).textTheme;

    if (site == null && bags.isEmpty) {
      return _Panel(
        child: Column(
          children: [
            const CircleAvatar(
              radius: 34,
              backgroundColor: AppColors.saffron,
              child: Icon(
                Icons.shopping_bag_outlined,
                color: AppColors.ink,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            Text('Your first bag', style: text.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Claim or join a mission first. Assign a tag before the lead marks it done.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => widget.go(2),
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Go to Missions'),
            ),
          ],
        ),
      );
    }

    if (site != null && (bags.isEmpty || needsTag || _adding)) {
      final id = site['id'] as String;
      final pause = store.hot
          ? 'Heat warning. Bag assignment is paused.'
          : store.isStopped(id)
              ? 'Work stopped. Check with the organizer.'
              : null;
      final submit = _busy || pause != null ? null : () => _issue(id);
      return _Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Get my bag', style: text.titleLarge),
            const SizedBox(height: 12),
            if (missions.length > 1)
              DropdownButton<String>(
                isExpanded: true,
                value: id,
                items: [
                  for (final r in missions)
                    DropdownMenuItem<String>(
                      value: r['id'] as String,
                      child: Text(
                        r['title'] as String,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _busy
                    ? null
                    : (value) => setState(() {
                          _missionId = value;
                          _adding = true;
                          _error = null;
                        }),
              )
            else
              Text(site['title'] as String, style: text.titleMedium),
            const SizedBox(height: 8),
            const Text(
              'Enter the code on your own bag. Use a different tag for every bag.',
            ),
            const SizedBox(height: 20),
            _TagField(_code, submit),
            const SizedBox(height: 16),
            if (pause != null) _ErrorNote(pause),
            if (_error != null) _ErrorNote(_error!),
            FilledButton(
              onPressed: submit,
              child: Text(_busy ? 'Assigning…' : 'Assign bag'),
            ),
            if (bags.isNotEmpty)
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _adding = false;
                          _selected = bags.first['code'] as String;
                          _error = null;
                        }),
                child: const Text('Show my bags'),
              ),
          ],
        ),
      );
    }

    final bag = bags.where((b) => b['code'] == _selected).firstOrNull ??
        preferredBag ??
        bags.first;
    final tag = bag['code'] as String;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (bags.length > 1) ...[
          DropdownButton<String>(
            isExpanded: true,
            value: tag,
            items: [
              for (final b in bags)
                DropdownMenuItem<String>(
                  value: b['code'] as String,
                  child: Text(
                    "${b['code']} · ${_mission(store, b)}",
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (value) => setState(() => _selected = value),
          ),
          const SizedBox(height: 12),
        ],
        if (_error != null) _ErrorNote(_error!),
        if (bag['status'] == 'weighed')
          _Receipt(bag: bag, total: store.xp)
        else ...[
          _BagTag(code: tag, title: _mission(store, bag)),
          const SizedBox(height: 16),
          _Timeline(status: bag['status'] as String),
          if (missions.any((r) => r['id'] == bag['reportId'])) ...[
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                store.focusMission(bag['reportId'] as String);
                widget.go(2);
              },
              child: const Text('Back to Missions'),
            ),
          ],
        ],
        if (site != null)
          TextButton.icon(
            onPressed: () => setState(() => _adding = true),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Assign another bag'),
          ),
      ],
    );
  }
}

class _BagTag extends StatelessWidget {
  const _BagTag({required this.code, required this.title});

  final String code;
  final String title;

  Future<void> _copy(BuildContext context) async {
    String message;
    try {
      await Clipboard.setData(ClipboardData(text: code));
      message = 'Bag code copied';
    } catch (_) {
      message = 'Copy unavailable. Type $code instead.';
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _showCode(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 40),
        child: Column(
          children: [
            QrImageView(
              data: code,
              size: 224,
              padding: const EdgeInsets.all(20),
              backgroundColor: Colors.white,
              semanticsLabel: 'Bag code $code',
            ),
            Text(code, style: Theme.of(ctx).textTheme.headlineSmall),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _Panel(
        color: AppColors.ink,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'MY BAG',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _copy(context),
                  tooltip: 'Copy bag code',
                  color: Colors.white,
                  icon: const Icon(Icons.copy_rounded),
                ),
                IconButton.filled(
                  onPressed: () => _showCode(context),
                  tooltip: 'Show QR code',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.saffron,
                    foregroundColor: AppColors.ink,
                  ),
                  icon: const Icon(Icons.qr_code_rounded),
                ),
              ],
            ),
            SelectableText(
              code,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(color: Colors.white)),
          ],
        ),
      );
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final steps = _steps.values.toList();
    final active = _steps.keys.toList().indexOf(status);
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Bag tracking', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          for (var i = 0; i < steps.length; i++)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: i == active
                            ? AppColors.saffron
                            : i < active
                                ? AppColors.ink
                                : AppColors.paper,
                        child: Icon(
                          i < active ? Icons.check_rounded : steps[i].$1,
                          color: i < active ? Colors.white : AppColors.ink,
                          size: 19,
                        ),
                      ),
                      if (i + 1 < steps.length)
                        Expanded(
                          child: Container(
                            width: 2,
                            color: i < active ? AppColors.ink : AppColors.line,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            steps[i].$2,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color:
                                  i <= active ? AppColors.ink : AppColors.muted,
                            ),
                          ),
                          if (i == active)
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                steps[i].$3,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const Text(
            'XP pending · Only verified net weights earn points.',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
