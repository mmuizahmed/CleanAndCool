part of 'missions_page.dart';

enum _Mode { details, review, stop }

enum _Choice { approve, refer, verify, heat, risk }

// Demo snapshots can contain the seed with no photo or a broken image.
Widget _photo(String raw, String label, {BoxFit fit = BoxFit.cover}) {
  const missing = ColoredBox(
    color: AppColors.paper,
    child: Icon(Icons.hide_image_outlined, semanticLabel: 'Photo unavailable'),
  );
  if (raw.isEmpty) return missing;
  try {
    return Image.memory(
      base64Decode(raw),
      semanticLabel: label,
      fit: fit,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => missing,
    );
  } on FormatException {
    return missing;
  }
}

class _Checklist extends StatefulWidget {
  const _Checklist(
      {required this.action, required this.onConfirm, this.field = false});

  final String action;
  final VoidCallback? onConfirm;
  final bool field;

  @override
  State<_Checklist> createState() => _ChecklistState();
}

class _ChecklistState extends State<_Checklist> {
  bool dry = false;
  bool open = false;
  bool requested = false;

  void _showChecks() {
    setState(() => requested = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        alignment: .35,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
              color: _gold, borderRadius: BorderRadius.circular(20)),
          child: const Row(children: [
            Icon(Icons.health_and_safety_outlined,
                size: 34, color: Color(0xffbe6b00)),
            SizedBox(width: 10),
            Expanded(
                child: Text(
              'Leave sharp or hazardous items for trained crews. Tell the organizer.',
              style: TextStyle(fontWeight: FontWeight.w700, height: 1.2),
            )),
          ]),
        ),
        if (widget.field && !requested) ...[
          const SizedBox(height: 10),
          FilledButton(
            onPressed: dry && open ? widget.onConfirm : _showChecks,
            child: Text(widget.action),
          ),
        ],
        const SizedBox(height: 12),
        Text('Check on site', style: Theme.of(context).textTheme.titleLarge),
        const Text('Stop for wet, mixed, smoking or unknown waste.'),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: dry,
          onChanged: (value) => setState(() => dry = value == true),
          title: const Text('Only clean, dry demo recyclables'),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: open,
          onChanged: (value) => setState(() => open = value == true),
          title: const Text('East desk is open and has room'),
        ),
        if (!widget.field || requested) ...[
          const SizedBox(height: 8),
          FilledButton(
            onPressed: dry && open ? widget.onConfirm : null,
            child: Text(widget.action),
          ),
        ],
      ],
    );
  }
}

class _MissionSheet extends StatelessWidget {
  const _MissionSheet({
    required this.store,
    required this.user,
    required this.id,
    required this.status,
    required this.mode,
  });

  final Store store;
  final String user;
  final String id;
  final String status;
  final _Mode mode;

  @override
  Widget build(BuildContext context) {
    final title = switch (mode) {
      _Mode.details => 'Mission details',
      _Mode.review => 'Demo reviewer',
      _Mode.stop => 'Stop work',
    };
    final type = Theme.of(context).textTheme;
    void choose(_Choice? choice) {
      if (ModalRoute.of(context)?.isCurrent ?? false) {
        Navigator.pop(context, choice);
      }
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: type.titleLarge)),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => choose(null),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            ListenableBuilder(
              listenable: store,
              builder: (context, _) {
                final r =
                    store.reports.where((row) => row['id'] == id).firstOrNull;
                if (r == null ||
                    store.userId != user ||
                    r['status'] != status ||
                    (mode == _Mode.stop && store.isStopped(id))) {
                  return const Text(
                    'Mission changed. Close and check the latest details.',
                  );
                }
                if (mode == _Mode.stop) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(r['title'], style: type.titleLarge),
                      const SizedBox(height: 8),
                      const Text(
                        'Step away and tell the organizer in person. No alert will be sent.',
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => choose(_Choice.risk),
                        child: const Text('Stop at this site'),
                      ),
                      if (!store.hot)
                        TextButton(
                          onPressed: () => choose(_Choice.heat),
                          child: const Text('Pause all work for heat'),
                        ),
                    ],
                  );
                }
                final pin =
                    '${r['lat'].toStringAsFixed(5)}, ${r['lng'].toStringAsFixed(5)}';
                final created = DateTime.parse(r['createdAt']).toLocal();
                final stamp =
                    MaterialLocalizations.of(context).formatMediumDate(created);
                final time = TimeOfDay.fromDateTime(created).format(context);
                final pending = status == 'pending';
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(r['title'], style: type.headlineSmall),
                    const SizedBox(height: 4),
                    Text('${_status(store, r).$1} · $stamp · $time'),
                    Text('Pin · $pin'),
                    if (r['note'] != '')
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(r['note']),
                      ),
                    if (r['ai'] != '')
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Possible materials · ${r['ai']}\nA person must check the site.',
                        ),
                      ),
                    const SizedBox(height: 16),
                    if (r['photo'] == '')
                      const Text('Demo site · no before photo'),
                    for (final key in [
                      'photo',
                      if (mode == _Mode.review || r['members'].contains(user))
                        'after',
                    ])
                      if (r[key] != '')
                        _proofFrame(
                            r[key], key == 'photo' ? 'Before' : 'After'),
                    if (mode == _Mode.review) ...[
                      const Divider(),
                      if (pending) ...[
                        _Checklist(
                          action: 'Approve mission',
                          onConfirm: () => choose(_Choice.approve),
                        ),
                        TextButton(
                          onPressed: () => choose(_Choice.refer),
                          child: const Text('Refer for professional review'),
                        ),
                      ] else ...[
                        const Text(
                          'Verify only after checking the site and available photos. This confirms site condition only.',
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => choose(_Choice.verify),
                          child: const Text('Verify site'),
                        ),
                      ],
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

Widget _proofFrame(String encoded, String label) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: AspectRatio(
          aspectRatio: 2,
          child: Stack(fit: StackFit.expand, children: [
            ColoredBox(
              color: AppColors.paper,
              child: _photo(encoded, '$label photo', fit: BoxFit.contain),
            ),
            Positioned(
                top: 10,
                left: 10,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                      color: Colors.black87,
                      shape: StadiumBorder(
                          side:
                              BorderSide(color: Colors.white.withAlpha(165)))),
                  child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 5, horizontal: 14),
                      child: Text(label,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900))),
                )),
          ]),
        ),
      ),
    );
