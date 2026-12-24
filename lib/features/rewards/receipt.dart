part of 'rewards_page.dart';

const _materials = {
  'pet': ('PET', 40),
  'aluminium': ('Aluminium', 100),
  'cardboard': ('Cardboard', 20),
  'rejected': ('Rejected', 0),
};

int _linePoints(Map<String, int> grams, String name) =>
    grams[name]! * _materials[name]!.$2 ~/ 1000;

int _points(Map<String, int> grams) =>
    _materials.keys.fold(0, (sum, name) => sum + _linePoints(grams, name));

int _accepted(Map<String, int> grams) =>
    grams['pet']! + grams['aluminium']! + grams['cardboard']!;

String _kg(int grams) =>
    grams % 1000 == 0 ? '${grams ~/ 1000}' : '${grams / 1000}';

class _Receipt extends StatelessWidget {
  const _Receipt({required this.bag, this.total});
  final Map<String, dynamic> bag;
  final int? total;

  @override
  Widget build(BuildContext context) {
    final grams = {for (final key in _materials.keys) key: bag[key] as int};
    final text = Theme.of(context).textTheme;
    final earned = total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Panel(
          color: AppColors.ink,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Expanded(
                    child: Text(
                      'VERIFIED REWARD',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: AppColors.saffron,
                    child: Icon(
                      Icons.emoji_events_rounded,
                      size: 30,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  "+${bag['xp']} XP",
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    color: AppColors.saffron,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "Bag ${bag['code']}",
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('Weight breakdown', style: text.titleLarge),
        const SizedBox(height: 12),
        _Breakdown(grams: grams),
        if (earned != null) ...[
          const SizedBox(height: 16),
          Text('Demo prize · $earned/250 XP', style: text.titleMedium),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (earned / 250).clamp(0.0, 1.0),
            minHeight: 10,
            borderRadius: BorderRadius.circular(8),
            color: AppColors.ink,
            backgroundColor: AppColors.line,
          ),
        ],
        const SizedBox(height: 12),
        const Text(
          'Demo points only. No cash value or redemption.',
          style: TextStyle(color: AppColors.muted),
        ),
      ],
    );
  }
}

class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.grams});
  final Map<String, int> grams;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final entry in _materials.entries) ...[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.value.$1, style: text.titleMedium),
                    Text(
                      '${_kg(grams[entry.key]!)} kg × ${entry.value.$2} XP/kg',
                      style: text.bodySmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                Text(
                  '${_linePoints(grams, entry.key)} XP',
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
          ],
          Text(
            '${_kg(_accepted(grams))} kg accepted · ${_points(grams)} XP',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text("${_kg(grams['rejected']!)} kg rejected", style: text.bodySmall),
        ],
      ),
    );
  }
}
