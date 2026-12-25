part of 'rewards_page.dart';

class _DemoBoard extends StatefulWidget {
  const _DemoBoard({required this.store});
  final Store store;

  @override
  State<_DemoBoard> createState() => _DemoBoardState();
}

class _DemoBoardState extends State<_DemoBoard> {
  static const _actions = {
    'issued': 'Confirm handover',
    'handed': 'Start transit',
    'transit': 'Confirm receipt',
  };

  final _query = TextEditingController();
  String? _code;
  String? _error;
  bool _busy = false;

  Map<String, dynamic>? get _bag =>
      widget.store.bags.where((b) => b['code'] == _code).firstOrNull;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _lookup() {
    FocusScope.of(context).unfocus();
    final tag = _tag(_query);
    setState(() {
      if (!RegExp(r'^CC-[0-9]{6}$').hasMatch(tag)) {
        _error = 'Use CC and six digits, e.g. CC-000184.';
      } else if (!widget.store.bags.any((b) => b['code'] == tag)) {
        _error = 'Unknown bag code. Check the tag and try again.';
      } else {
        _error = null;
        _code = tag;
      }
    });
  }

  Future<void> _record(String expected, {Map<String, int>? grams}) async {
    if (_busy) return;
    final tag = _code!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // The button may still describe a previous stage during a rapid double tap.
      if (_bag?['status'] != expected) {
        throw StateError('This bag changed. Check its current stage.');
      }
      if (grams == null) {
        await widget.store.advance(tag);
      } else {
        await widget.store.weigh(
          tag,
          pet: grams['pet']!,
          aluminium: grams['aluminium']!,
          cardboard: grams['cardboard']!,
          rejected: grams['rejected']!,
        );
        if (mounted) Scrollable.of(context).position.jumpTo(0);
      }
    } on StateError catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Save failed. Check the current stage before retrying.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bag = _bag;
    final status = bag?['status'] as String?;
    final action = _actions[status];
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Private demo · Simulated operator and vehicle',
          style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        if (_error != null) _ErrorNote(_error!),
        if (bag == null)
          _Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Look up a bag', style: text.titleLarge),
                const SizedBox(height: 16),
                _TagField(_query, _lookup),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _lookup,
                  icon: const Icon(Icons.search_rounded),
                  label: const Text('Find bag'),
                ),
              ],
            ),
          )
        else ...[
          Row(
            children: [
              VolunteerAvatar(userId: bag['owner'] as String, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_code!, style: text.titleLarge),
                    Text("Owner · ${bag['owner'] == 'muiz' ? 'Muiz' : 'Sara'}"),
                    Text(_mission(widget.store, bag), style: text.bodySmall),
                  ],
                ),
              ),
              IconButton.outlined(
                tooltip: 'Look up another bag',
                icon: const Icon(Icons.search_rounded),
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _query.clear();
                          _error = null;
                          _code = null;
                        }),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_busy) const LinearProgressIndicator(),
          if (action != null)
            _Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.saffron,
                        radius: 24,
                        child: Icon(_steps[status]!.$1, color: AppColors.ink),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            _steps[status]!.$2,
                            style: text.titleLarge,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('XP pending · Confirm each step separately.'),
                  const SizedBox(height: 16),
                  // Keep the next action inert while it replaces the last one.
                  TweenAnimationBuilder<double>(
                    key: ValueKey(status),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 180),
                    builder: (context, value, child) => IgnorePointer(
                      ignoring: value < 1,
                      child: Opacity(
                        opacity:
                            MediaQuery.disableAnimationsOf(context) ? 1 : value,
                        child: child,
                      ),
                    ),
                    child: FilledButton(
                      onPressed: _busy ? null : () => _record(status!),
                      child: Text(action),
                    ),
                  ),
                ],
              ),
            )
          else if (status == 'received')
            _WeighForm(
              key: ValueKey(_code),
              code: _code!,
              busy: _busy,
              onConfirm: (values) => _record('received', grams: values),
            )
          else if (status == 'weighed')
            _Receipt(bag: bag),
        ],
      ],
    );
  }
}

class _WeighForm extends StatefulWidget {
  const _WeighForm({
    super.key,
    required this.code,
    required this.busy,
    required this.onConfirm,
  });
  final String code;
  final bool busy;
  final ValueChanged<Map<String, int>> onConfirm;

  @override
  State<_WeighForm> createState() => _WeighFormState();
}

class _WeighFormState extends State<_WeighForm> {
  final _entries = <String, int>{};
  bool _showErrors = false;
  bool _confirming = false;

  void _change(String name, String value) {
    final grams =
        RegExp(r'^[0-9]+$').hasMatch(value) ? int.tryParse(value) : null;
    setState(() {
      if (grams != null && grams <= 1000000) {
        _entries[name] = grams;
      } else {
        _entries.remove(name);
      }
    });
  }

  bool get _complete => _entries.length == _materials.length;
  bool get _valid => _complete && _entries.values.any((value) => value > 0);

  Future<void> _review() async {
    if (_confirming || widget.busy) return;
    FocusScope.of(context).unfocus();
    if (!_valid) {
      setState(() => _showErrors = true);
      return;
    }
    _confirming = true;
    final values = Map<String, int>.unmodifiable(_entries);
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Verify ${widget.code}?',
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            _Breakdown(grams: values),
            const SizedBox(height: 16),
            const Text('These weights are final. Each bag earns points once.'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                if (ModalRoute.of(ctx)?.isCurrent == true)
                  Navigator.pop(ctx, true);
              },
              child: Text('Verify · ${_points(values)} XP'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Edit weights'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    _confirming = false;
    if (confirmed == true) widget.onConfirm(values);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Board received · Weigh bag', style: text.titleLarge),
        const SizedBox(height: 8),
        const Text(
          'Enter net grams without the container. Use 0 for missing materials.',
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, box) {
            final width = box.maxWidth;
            final single = width < MediaQuery.textScalerOf(context).scale(308);
            return Wrap(
              spacing: 12,
              runSpacing: 16,
              children: [
                for (final entry in _materials.entries)
                  SizedBox(
                    width: single ? width : (width - 12) / 2,
                    child: TextField(
                      key: ValueKey(entry.key),
                      enabled: !widget.busy,
                      keyboardType: TextInputType.number,
                      textInputAction: entry.key == 'rejected'
                          ? TextInputAction.done
                          : TextInputAction.next,
                      onChanged: (value) => _change(entry.key, value),
                      decoration: InputDecoration(
                        labelText: entry.value.$1,
                        suffixText: 'g',
                        errorText:
                            _showErrors && !_entries.containsKey(entry.key)
                                ? '0–1000000'
                                : null,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        if (_showErrors && !_valid)
          _ErrorNote(
            _complete
                ? 'Enter a positive total weight.'
                : 'Use whole grams from 0 to 1,000,000 for every entry.',
          ),
        if (_valid)
          _Panel(
            color: AppColors.mint,
            child: Text(
              '${_kg(_accepted(_entries))} kg accepted · ${_points(_entries)} XP possible',
              style: text.titleMedium,
            ),
          )
        else
          const Text('Rejected material earns 0 XP.'),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: widget.busy ? null : _review,
          child: const Text('Review weights'),
        ),
      ],
    );
  }
}
