import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/store.dart';
import '../../core/theme.dart';
import '../../core/volunteer_avatar.dart';

part 'my_bags.dart';
part 'demo_board.dart';
part 'receipt.dart';

class RewardsPage extends StatefulWidget {
  const RewardsPage({super.key, required this.store, required this.go});

  final Store store;
  final ValueChanged<int> go;

  @override
  State<RewardsPage> createState() => _RewardsPageState();
}

enum _View { bags, board }

class _RewardsPageState extends State<RewardsPage> {
  _View _view = _View.bags;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return SingleChildScrollView(
      key: ValueKey((_view, store.userId)),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Text('Profile',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.4)),
              _Panel(
                color: AppColors.mint,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset('lib/core/art/coin.png',
                        width: 25,
                        height: 25,
                        cacheWidth: 80,
                        excludeFromSemantics: true),
                    const SizedBox(width: 6),
                    Text(
                      '${store.xp} XP',
                      semanticsLabel: 'My total, ${store.xp} XP',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SegmentedButton<_View>(
            expandedInsets: EdgeInsets.zero,
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.ink,
              selectedBackgroundColor: AppColors.teal,
              selectedForegroundColor: Colors.white,
              minimumSize: const Size(48, 48),
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
              side: const BorderSide(color: AppColors.line),
            ),
            segments: const [
              ButtonSegment(value: _View.bags, label: Text('My bag')),
              ButtonSegment(value: _View.board, label: Text('Demo board')),
            ],
            selected: {_view},
            onSelectionChanged: (value) {
              FocusScope.of(context).unfocus();
              setState(() => _view = value.single);
            },
          ),
          const SizedBox(height: 20),
          if (_view == _View.bags)
            _MyBags(store: store, go: widget.go)
          else
            _DemoBoard(store: store),
        ],
      ),
    );
  }
}

const _steps = {
  'issued': (
    Icons.shopping_bag_outlined,
    'Bag assigned',
    'Keep your tag attached',
  ),
  'handed': (Icons.handshake_outlined, 'Handed over', 'East desk'),
  'transit': (Icons.local_shipping_outlined, 'In transit', 'Demo vehicle'),
  'received': (Icons.inventory_2_outlined, 'Board received', 'Ready to weigh'),
  'weighed': (Icons.verified_outlined, 'Weighed', 'Net weights verified'),
};

class _Panel extends StatelessWidget {
  const _Panel({
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final Color color;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
          border:
              color == Colors.white ? Border.all(color: AppColors.line) : null,
        ),
        child: child,
      );
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            message,
            style: const TextStyle(
              color: AppColors.alert,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
}

class _TagField extends StatelessWidget {
  const _TagField(this.controller, this.submit);
  final TextEditingController controller;
  final VoidCallback? submit;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        enabled: submit != null,
        autocorrect: false,
        textCapitalization: TextCapitalization.characters,
        onSubmitted: (_) => submit?.call(),
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.sell_outlined),
          labelText: 'Bag code',
          hintText: 'CC-000184',
        ),
      );
}

String _tag(TextEditingController controller) =>
    controller.text.trim().toUpperCase();

String _mission(Store store, Map<String, dynamic> bag) =>
    store.reports
        .where((row) => row['id'] == bag['reportId'])
        .firstOrNull?['title'] as String? ??
    'Mission unavailable';
