import 'package:flutter/material.dart';

import 'store.dart';
import 'theme.dart';

void showStreak(BuildContext context, Store store) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => ListenableBuilder(
        listenable: store, builder: (context, _) => _Calendar(store: store)),
  );
}

class StreakButton extends StatelessWidget {
  const StreakButton({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'Your cleanup streak',
        child: TextButton.icon(
          onPressed: () => showStreak(context, store),
          icon: Image.asset('lib/core/art/fire.png',
              width: 27,
              height: 30,
              cacheWidth: 100,
              excludeFromSemantics: true),
          label: Text('${store.streak}',
              semanticsLabel: '${store.streak} day streak',
              style:
                  const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
          style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6)),
        ),
      );
}

class _Calendar extends StatelessWidget {
  const _Calendar({required this.store});
  final Store store;
  @override
  Widget build(BuildContext context) {
    final today = store.today;
    final days = store.activeDays;
    final count = store.streak;
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return SafeArea(
        child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Image.asset('lib/core/art/fire.png', height: 72, cacheHeight: 220),
        Text('$count-day streak',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
            days.contains(today)
                ? 'You’re on the board today!'
                : count > 0
                    ? 'Yesterday’s cleanup still counts.'
                    : 'Start with a verified cleanup.',
            textAlign: TextAlign.center),
        const SizedBox(height: 20),
        Row(children: [
          for (int day = today - 6; day <= today; day++)
            Expanded(
                child: Column(children: [
              Text(letters[DateTime.fromMillisecondsSinceEpoch(
                          day * Duration.millisecondsPerDay,
                          isUtc: true)
                      .weekday -
                  1]),
              const SizedBox(height: 6),
              CircleAvatar(
                  radius: 16,
                  backgroundColor:
                      days.contains(day) ? AppColors.saffron : AppColors.paper,
                  child: Icon(days.contains(day) ? Icons.check : Icons.remove,
                      size: 19,
                      color:
                          days.contains(day) ? AppColors.ink : AppColors.muted,
                      semanticLabel:
                          days.contains(day) ? 'Verified' : 'No verification')),
            ]))
        ]),
        const SizedBox(height: 20),
        const Text(
            'Every teammate gets one day when a reviewer verifies a site. Consecutive days count from midnight in Karachi. A missed day breaks the streak.'),
        const SizedBox(height: 10),
        const Text(
            'Only recorded on this device. Streaks give no XP. Always pause for heat or risk.'),
        const SizedBox(height: 18),
        FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it')),
      ]),
    ));
  }
}
