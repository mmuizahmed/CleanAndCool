import 'package:flutter/material.dart';

import 'store.dart';
import 'theme.dart';

class StreakButton extends StatelessWidget {
  const StreakButton({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final days = store.streak;
    return Tooltip(
      message: 'Your cleanup streak',
      child: ActionChip(
        elevation: 2,
        shadowColor: Colors.black38,
        avatar: const Icon(Icons.local_fire_department_rounded,
            color: Color(0xffff5e18), size: 24),
        backgroundColor: Colors.white,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        label: Text('$days',
            semanticsLabel: '$days day streak',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        onPressed: () => showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (_) => ListenableBuilder(
                listenable: store,
                builder: (context, _) => _calendar(context))),
      ),
    );
  }

  Widget _calendar(BuildContext context) {
    final today = store.today;
    final days = store.activeDays;
    final count = store.streak;
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return SafeArea(
        child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Icon(Icons.local_fire_department_rounded,
            color: Color(0xffff5e18), size: 64),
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
