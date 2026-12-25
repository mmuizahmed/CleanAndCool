part of 'circle_page.dart';

/// Only the current volunteer's verified sites can replace the illustration.
/// Reactions and notes are private, temporary UI state, never survey evidence.
class _Comparison extends StatefulWidget {
  const _Comparison({
    super.key,
    required this.user,
    required this.onMission,
    this.site,
    this.xp = 0,
  });

  final String user;
  final VoidCallback onMission;
  final Map<String, dynamic>? site;
  final int xp;

  @override
  State<_Comparison> createState() => _ComparisonState();
}

class _ComparisonState extends State<_Comparison>
    with AutomaticKeepAliveClientMixin {
  bool _liked = false;
  String _note = '';

  @override
  bool get wantKeepAlive => _liked || _note.isNotEmpty;

  void _react() {
    setState(() => _liked = !_liked);
    updateKeepAlive();
  }

  Future<void> _editNote() async {
    var draft = _note;
    final edited = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 4, 20, MediaQuery.viewInsetsOf(ctx).bottom + 32),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Private note', style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
              'Only for this demo session. Keep names and personal details out.'),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: draft,
            onChanged: (value) => draft = value,
            maxLines: 3,
            maxLength: 180,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'What did you notice?'),
          ),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, draft.trim()),
              child: const Text('Keep note')),
          if (_note.isNotEmpty)
            TextButton(
                onPressed: () => Navigator.pop(ctx, ''),
                child: const Text('Clear note')),
        ]),
      ),
    );
    if (mounted && edited != null) {
      setState(() => _note = edited);
      updateKeepAlive();
    }
  }

  Widget _picture(bool before) {
    final site = widget.site;
    if (site == null) {
      // Both halves of the paired illustration must stay registered during a drag.
      return ClipRect(
          child: FractionallySizedBox(
        heightFactor: 2,
        alignment: before ? Alignment.topCenter : Alignment.bottomCenter,
        child: Image.asset('lib/core/art/beach.png',
            fit: BoxFit.cover, excludeFromSemantics: true),
      ));
    }
    const failed = ColoredBox(
        color: AppColors.paper,
        child: Center(
            child: Icon(Icons.broken_image_outlined,
                semanticLabel: 'Photo unavailable')));
    try {
      return Image.memory(
          base64Decode(site[before ? 'photo' : 'after'] as String),
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (_, __, ___) => failed);
    } on FormatException {
      return failed;
    }
  }

  Widget _slider() => _Wipe(before: _picture(true), after: _picture(false));

  void _enlarge() {
    showDialog<void>(
        context: context,
        builder: (ctx) => Dialog.fullscreen(
              backgroundColor: AppColors.ink,
              child: SafeArea(
                  child: Column(children: [
                Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      tooltip: 'Close comparison',
                      color: Colors.white,
                      icon: const Icon(Icons.close_rounded),
                    )),
                Expanded(
                    child: Center(
                        child:
                            AspectRatio(aspectRatio: 1.62, child: _slider()))),
                const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('Drag to compare · Private demo',
                        style: TextStyle(color: Colors.white))),
              ])),
            ));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final site = widget.site;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          _Portrait(user: widget.user, diameter: 54),
          const SizedBox(width: 9),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(children: [
                  Flexible(
                      child: Text(
                          site == null ? 'Clifton Beach' : _name(widget.user),
                          style: text.titleLarge)),
                  if (site != null)
                    const Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: Icon(Icons.verified_rounded,
                          color: _green,
                          size: 18,
                          semanticLabel: 'Site verified'),
                    ),
                ]),
                Text(
                    site == null
                        ? 'Karachi · Illustrated demo'
                        : site['title'] as String,
                    style: text.bodyMedium),
              ])),
          IconButton(
              onPressed: _enlarge,
              tooltip: 'Enlarge comparison',
              icon: const Icon(Icons.fullscreen_rounded)),
        ]),
        const SizedBox(height: 8),
        ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(aspectRatio: 1.62, child: _slider())),
        const SizedBox(height: 4),
        Row(children: [
          IconButton(
            tooltip: _liked ? 'Remove reaction' : 'Like for this session',
            onPressed: _react,
            icon: Icon(
                _liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: _liked ? _green : AppColors.ink,
                size: 28),
          ),
          IconButton(
            tooltip: 'Private note',
            onPressed: _editNote,
            icon: Icon(
                _note.isEmpty
                    ? Icons.chat_bubble_outline_rounded
                    : Icons.chat_bubble_rounded,
                color: _note.isEmpty ? AppColors.ink : _green,
                size: 25),
          ),
          IconButton(
            tooltip: site == null ? 'Browse missions' : 'View mission',
            onPressed: widget.onMission,
            icon: const Icon(Icons.open_in_new_rounded),
          ),
          const SizedBox(width: 6),
          Container(width: 1, height: 26, color: AppColors.line),
          const SizedBox(width: 8),
          Expanded(
              child: Align(
                  alignment: Alignment.centerRight,
                  child: DecoratedBox(
                    decoration: const ShapeDecoration(
                        shape: StadiumBorder(),
                        gradient:
                            LinearGradient(colors: [_mint, Color(0xffb5f6cf)])),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 7, horizontal: 12),
                      child: Text(
                          site == null ? 'Demo only' : '${widget.xp} bag XP',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Color(0xff004f22))),
                    ),
                  ))),
        ]),
        if (_note.isNotEmpty)
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(_note, style: text.bodyMedium)),
      ]),
    );
  }
}

class _Wipe extends StatefulWidget {
  const _Wipe({required this.before, required this.after});
  final Widget before;
  final Widget after;

  @override
  State<_Wipe> createState() => _WipeState();
}

class _WipeState extends State<_Wipe> {
  double _split = .5;

  void _set(double value) => setState(() => _split = value.clamp(0.0, 1.0));

  Widget _label(String text) => DecoratedBox(
        decoration: BoxDecoration(
            color: const Color(0xaa15242b),
            borderRadius: BorderRadius.circular(11)),
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 10),
            child: Text(text,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13))),
      );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, bounds) {
      final x = bounds.maxWidth * _split;
      String percentage(double value) =>
          '${(value.clamp(0, 1) * 100).round()}% before';
      return Semantics(
        slider: true,
        label: 'Compare before and after',
        value: percentage(_split),
        increasedValue: percentage(_split + .1),
        decreasedValue: percentage(_split - .1),
        onIncrease: () => _set(_split + .1),
        onDecrease: () => _set(_split - .1),
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                _set(_split + .1),
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                _set(_split - .1),
          },
          child: Focus(
              child: GestureDetector(
            key: const ValueKey('comparison-slider'),
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _set(d.localPosition.dx / bounds.maxWidth),
            onHorizontalDragUpdate: (d) =>
                _set(d.localPosition.dx / bounds.maxWidth),
            child: Stack(fit: StackFit.expand, children: [
              widget.after,
              ClipRect(clipper: _BeforeClip(_split), child: widget.before),
              Positioned(
                  left: x - 1.5,
                  top: 0,
                  bottom: 0,
                  width: 3,
                  child: const ColoredBox(color: Colors.white)),
              Positioned(top: 10, left: 10, child: _label('Before')),
              Positioned(top: 10, right: 10, child: _label('After')),
              Positioned(
                left: (x - 16).clamp(0.0, bounds.maxWidth - 32),
                top: bounds.maxHeight / 2 - 16,
                child: const Material(
                  shape: CircleBorder(),
                  elevation: 4,
                  color: Colors.white,
                  child: SizedBox.square(
                      dimension: 32,
                      child: RotatedBox(
                          quarterTurns: 1,
                          child: Icon(Icons.unfold_more_rounded, size: 22))),
                ),
              ),
            ]),
          )),
        ),
      );
    });
  }
}

class _BeforeClip extends CustomClipper<Rect> {
  const _BeforeClip(this.fraction);
  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(_BeforeClip oldClipper) => fraction != oldClipper.fraction;
}
