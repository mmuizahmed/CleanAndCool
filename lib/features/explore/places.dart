part of 'explore_page.dart';

class _Place {
  const _Place(this.label, this.name, this.distance, this.icon, this.color,
      this.instructions);
  final String label, name, distance, instructions;
  final IconData icon;
  final Color color;
}

const _parkPlaces = [
  _Place(
      'Water',
      'Garden gate',
      '80 m',
      Icons.water_drop_rounded,
      Color(0xff138be8),
      'Follow the sample path toward the garden gate. Look for the refill desk beside the benches.'),
  _Place(
      'Shade',
      'Garden canopy',
      '30 m',
      Icons.park_rounded,
      Color(0xff008747),
      'Follow the right-hand path from the lawn to the shaded benches under the trees.'),
];

const _cafePlaces = [
  _Place(
      'Water',
      'East lobby',
      '60 m',
      Icons.water_drop_rounded,
      Color(0xff1286ef),
      'From the café, follow the covered path to the east lobby. Look for the refill desk by reception.'),
  _Place('Shade', 'Courtyard', '110 m', Icons.park_rounded, Color(0xff0a9c61),
      'From the café, turn toward the courtyard. Benches are under the canopy opposite the lobby.'),
];

class _ResourceCard extends StatelessWidget {
  const _ResourceCard(this.place, {required this.hot});
  final _Place place;
  final bool hot;

  @override
  Widget build(BuildContext context) => Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: AppColors.paper, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(
              backgroundColor: place.color,
              child: Icon(place.icon, color: Colors.white)),
          const SizedBox(width: 12),
          Expanded(
              child: Text('${place.name} · ${place.distance}',
                  style: Theme.of(context).textTheme.titleLarge)),
        ]),
        const SizedBox(height: 12),
        Text(place.instructions),
        const SizedBox(height: 8),
        Text('Demo check · ${hot ? "13:55" : "07:55"} PKT',
            style: Theme.of(context).textTheme.titleMedium),
        const Text(
            'Available in the rehearsal. Confirm access with the organizer.'),
      ]));
}

bool _inVenue(Map<String, dynamic> r, Store store) =>
    (r['lat'] - (store.parkDemo ? 24.847 : 24.943)).abs() <= .001001 &&
    (r['lng'] - (store.parkDemo ? 67.033 : 67.045)).abs() <= .002001;

(String, Color, IconData) _status(Map<String, dynamic> r, Store store) {
  if (store.isStopped(r['id']))
    return ('Stopped · Ask organizer', AppColors.alert, Icons.pan_tool_rounded);
  return switch (r['status']) {
    'open' => store.hot
        ? ('Paused for heat', AppColors.alert, Icons.recycling_rounded)
        : ('Open to claim', const Color(0xff007349), Icons.recycling_rounded),
    'pending' => (
        'Pending review',
        const Color(0xff8b500c),
        Icons.access_time_filled_rounded
      ),
    'claimed' => store.hot
        ? ('Team paused for heat', AppColors.alert, Icons.groups_rounded)
        : ('Team active', AppColors.blue, Icons.groups_rounded),
    'submitted' => (
        'Done · awaiting review',
        const Color(0xff6941b5),
        Icons.fact_check_rounded
      ),
    'verified' => (
        'Site verified',
        const Color(0xff007349),
        Icons.verified_rounded
      ),
    _ => ('Referred · No field work', AppColors.alert, Icons.shield_rounded),
  };
}

class _MissionRow extends StatelessWidget {
  const _MissionRow(this.report, this.store, {required this.onTap});
  final Map<String, dynamic> report;
  final Store store;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final (status, color, icon) = _status(report, store);
    return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: CircleAvatar(
            backgroundColor: color.withAlpha(24),
            radius: 22,
            child: Icon(icon, color: color)),
        title: Text(report['title'],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        subtitle: Text(status,
            style: TextStyle(
                color: color, fontWeight: FontWeight.w600, fontSize: 13)),
        trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.ink),
        onTap: onTap);
  }
}

class _Nearby extends StatefulWidget {
  const _Nearby({required this.store});
  final Store store;
  @override
  State<_Nearby> createState() => _NearbyState();
}

class _NearbyState extends State<_Nearby> {
  String query = '';
  bool matches(String name) => name.toLowerCase().contains(query);
  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final results =
            widget.store.reports.where((r) => matches(r['title'])).toList();
        final places = (widget.store.parkDemo ? _parkPlaces : _cafePlaces)
            .where((p) => matches(p.label) || matches(p.name));
        return SafeArea(
            child: Padding(
                padding: EdgeInsets.only(
                    bottom: MediaQuery.viewInsetsOf(context).bottom),
                child: ListView(
                    shrinkWrap: true,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
                    children: [
                      Text('Explore Karachi',
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 16),
                      TextField(
                          onChanged: (v) =>
                              setState(() => query = v.toLowerCase().trim()),
                          decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.search),
                              hintText: 'Search places and missions')),
                      const SizedBox(height: 14),
                      for (final p in places)
                        ListTile(
                            onTap: () => Navigator.pop(context, p),
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 6),
                            leading: CircleAvatar(
                                backgroundColor: p.color,
                                child: Icon(p.icon, color: Colors.white)),
                            title: Text('${p.label} · ${p.name}'),
                            subtitle: Text(
                                '${p.distance} · ${widget.store.hot ? "13:55" : "07:55"} PKT · Demo'),
                            trailing: const Icon(Icons.chevron_right_rounded)),
                      const Divider(),
                      Text('Missions · ${results.length}',
                          style: Theme.of(context).textTheme.titleLarge),
                      if (results.isEmpty)
                        const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Text('No matching missions.')),
                      for (final r in results)
                        _MissionRow(r, widget.store,
                            onTap: () => Navigator.pop(context, r['id'])),
                    ])));
      });
}
