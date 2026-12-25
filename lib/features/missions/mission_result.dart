part of 'missions_page.dart';

Widget _art(String name, double size, IconData fallback) => Image.asset(
      'lib/core/art/$name.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      cacheWidth: (size * 2.5).ceil(),
      errorBuilder: (_, __, ___) =>
          Icon(fallback, size: size, color: const Color(0xffeda300)),
    );

Widget _circleButton(String label, IconData icon, VoidCallback action) =>
    Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 2,
      shadowColor: Colors.black38,
      child: IconButton(
        tooltip: label,
        onPressed: action,
        icon: Icon(icon, color: AppColors.ink, size: 25),
      ),
    );

class _MissionResult extends StatelessWidget {
  const _MissionResult({
    required this.store,
    required this.report,
    required this.onDetails,
    required this.onClose,
    required this.onMap,
    required this.openCircle,
  });

  final Store store;
  final _Report report;
  final VoidCallback onDetails;
  final VoidCallback onClose;
  final VoidCallback onMap;
  final VoidCallback? openCircle;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final myBags = store.bags.where(
        (b) => b['owner'] == store.userId && b['reportId'] == report['id']);
    final weighed = myBags.where((b) => b['status'] == 'weighed');
    final xp = weighed.fold<int>(0, (sum, b) => sum + (b['xp'] as int));
    final caption = myBags.isEmpty
        ? 'No bag assigned'
        : weighed.isEmpty
            ? 'XP pending'
            : '+$xp XP';
    final mascotSize =
        (MediaQuery.sizeOf(context).height * .27).clamp(168.0, 255.0);
    return CustomPaint(
      painter: const _Burst(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            _circleButton(
                'Mission details', Icons.info_outline_rounded, onDetails),
            Expanded(
                child: Center(
              child: DecoratedBox(
                decoration: const ShapeDecoration(
                    color: Color(0xffadf7bf),
                    shape: StadiumBorder(
                        side: BorderSide(width: 2, color: Colors.white))),
                child: Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.check_circle_rounded,
                          color: _leaf, size: 24),
                      const SizedBox(width: 5),
                      Flexible(
                          child:
                              Text('Site verified', style: type.titleMedium)),
                    ])),
              ),
            )),
            _circleButton('Close result', Icons.close_rounded, onClose),
          ]),
          const SizedBox(height: 14),
          Semantics(
              liveRegion: true,
              child: Text('Mission complete!',
                  textAlign: TextAlign.center,
                  style: type.headlineSmall
                      ?.copyWith(fontSize: 33, letterSpacing: -1.2))),
          const SizedBox(height: 4),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.place_rounded),
            const SizedBox(width: 5),
            Flexible(
                child: Text(report['title'],
                    textAlign: TextAlign.center, style: type.titleLarge)),
          ]),
          const SizedBox(height: 12),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: .87, end: 1),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 320),
            curve: Curves.easeOutBack,
            builder: (_, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: SizedBox(
                height: mascotSize + 18,
                child: Stack(alignment: Alignment.topCenter, children: [
                  Positioned(
                      bottom: 2,
                      child: Transform.scale(
                        scaleX: 7,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(colors: [
                              Color(0x77468001),
                              Color(0x00468001),
                            ]),
                          ),
                          child: SizedBox.square(dimension: 18),
                        ),
                      )),
                  _art('mascot', mascotSize, Icons.emoji_events_rounded),
                  Positioned(
                      top: mascotSize * .01,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Transform.translate(
                            offset: Offset(mascotSize * .33, 0),
                            child: _art('coin', mascotSize * .26,
                                Icons.monetization_on_rounded)),
                      )),
                ])),
          ),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _art('coin', 42, Icons.monetization_on_rounded),
            const SizedBox(width: 8),
            Flexible(
                child: Text(caption,
                    textAlign: TextAlign.center, style: type.headlineSmall)),
          ]),
          const SizedBox(height: 4),
          const Text('Only weighed materials earn XP.',
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Material(
            shape: RoundedRectangleBorder(
                side: const BorderSide(color: AppColors.line),
                borderRadius: BorderRadius.circular(20)),
            color: Colors.white,
            clipBehavior: Clip.antiAlias,
            child: Row(children: [
              Expanded(
                  child: Tooltip(
                      message: 'Your cleanup streak',
                      child: InkWell(
                          onTap: () => showStreak(context, store),
                          child: _stat(
                              'fire',
                              Icons.local_fire_department_rounded,
                              '${store.streak} day${store.streak == 1 ? '' : 's'} in a row')))),
              Container(width: 1, height: 24, color: AppColors.line),
              Expanded(
                  child: _stat('coin', Icons.monetization_on_rounded,
                      '${store.xp} XP total')),
            ]),
          ),
          const SizedBox(height: 16),
          if (openCircle != null)
            FilledButton(
                onPressed: openCircle, child: const Text('Open Circle')),
          TextButton(
              onPressed: onMap,
              child: Text('Back to map',
                  style: type.titleLarge?.copyWith(color: _leaf))),
        ]),
      ),
    );
  }

  Widget _stat(String art, IconData icon, String label) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _art(art, 29, icon),
          const SizedBox(width: 6),
          Flexible(
              child: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.w900))),
        ]),
      );
}

class _Burst extends CustomPainter {
  const _Burst();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center.translate(0, -size.height * .12);
    final backdrop = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xffcbfb76),
          Color(0xffeaffd3),
          Colors.white,
          Colors.white
        ],
        stops: [0, .47, .88, 1],
      ).createShader(rect);
    canvas.drawRect(rect, backdrop);
    canvas.save();
    canvas.clipRect(rect);
    canvas.translate(center.dx, center.dy);
    final ray = Path()
      ..moveTo(0, 0)
      ..lineTo(0, -size.height)
      ..lineTo(size.width * .26, -size.height)
      ..close();
    for (int i = 0; i < 22; i++) {
      canvas.drawPath(ray, Paint()..color = const Color(0x50ffffff));
      canvas.rotate(math.pi / 11);
    }
    canvas.restore();
    canvas.drawRect(
        rect,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(0, -.24),
            radius: .63,
            colors: [Colors.white, Color(0xbaffffff), Color(0x00ffffff)],
          ).createShader(rect));

    // Confetti leaves the center clear for the mascot.
    for (final sign in [-1, 1]) {
      for (var i = 0; i < 5; i++) {
        final x = center.dx + sign * size.width * (.32 + (i % 2) * .09);
        final y = center.dy + (i - 2) * size.width * .125 + sign * 9;
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate((i.isEven ? 1 : -1) * sign * .8);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                const Rect.fromLTWH(-3, -8, 6, 16), const Radius.circular(3)),
            Paint()
              ..color =
                  i.isEven ? const Color(0xffffbb07) : const Color(0xff21be27));
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_Burst oldDelegate) => false;
}
