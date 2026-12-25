import 'package:flutter/material.dart';

import '../../core/store.dart';
import '../../core/theme.dart';

const _yellow = Color(0xFFFFFC00);
const _softGrey = Color(0xFFF3F4F6);
const _choices = {
  'clear': ('Clear', Icons.check_circle_outline_rounded),
  'returned': ('Returned', Icons.replay_rounded),
  'unknown': ('Unknown', Icons.help_outline_rounded),
};

typedef RecheckResult = ({
  String outcome,
  int? litterCount,
  DateTime checkedAt,
});

/// Sheet content for a verified report. The parent owns the modal and storage.
class RecheckCard extends StatelessWidget {
  const RecheckCard({
    super.key,
    required this.store,
    required this.reportId,
    required this.onSave,
    this.lastCheck,
  });

  final Store store;
  final String reportId;

  /// Persist 'clear', 'returned' or 'unknown' and an optional piece count.
  /// Complete only on success. Throw a user-safe StateError for stale actions.
  final Future<void> Function(String outcome, int? litterCount) onSave;

  /// The parent's confirmed result for this report, including on reopening.
  /// The starter Store has no recheck reader. Absence means unknown.
  final RecheckResult? lastCheck;

  Map<String, dynamic>? get _report =>
      store.reports.where((r) => r['id'] == reportId).firstOrNull;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final report = _report;
        if (report == null || report['status'] != 'verified') {
          return const SizedBox.shrink();
        }
        final lead = report['lead'];
        final reviewer = store.userId;
        final createdAt = report['createdAt'];
        String? blocked;
        if (lead is! String || lead.isEmpty) {
          blocked = 'The cleanup lead is missing. Check the report first.';
        } else if (lead == reviewer) {
          blocked = 'Ask another adult to recheck after the next break. '
              'The cleanup lead can’t record this check.';
        } else if (store.hot) {
          blocked =
              'Demo heat alert. Wait until outdoor work resumes to recheck.';
        }

        bool isCurrent() {
          final current = _report;
          return current != null &&
              current['status'] == 'verified' &&
              current['createdAt'] == createdAt &&
              current['lead'] == lead &&
              store.userId == reviewer &&
              !store.hot;
        }

        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Material(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: const ShapeDecoration(
                        color: Color(0xFFDADCE0),
                        shape: StadiumBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _Header(report['title'] as String),
                  const SizedBox(height: 16),
                  if (lastCheck case final check?)
                    _Receipt(check)
                  else if (blocked != null) ...[
                    const _MissingCheck(),
                    Text(blocked),
                  ] else
                    _RecheckForm(
                      key: ValueKey((
                        store,
                        reportId,
                        createdAt,
                        lead,
                        reviewer,
                      )),
                      onSave: onSave,
                      isCurrent: isCurrent,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.landmark);

  final String landmark;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(
        radius: 24,
        backgroundColor: _yellow,
        child: Icon(Icons.pin_drop_outlined, color: Colors.black, size: 28),
      ),
      title: const Text(
        'Site recheck',
        style: TextStyle(
          color: Colors.black,
          fontSize: 26,
          fontWeight: FontWeight.w900,
          height: 1.2,
        ),
      ),
      subtitle: Text(
        landmark,
        style: const TextStyle(
          color: Colors.black87,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MissingCheck extends StatelessWidget {
  const _MissingCheck();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Text(
        'No check yet · Unknown',
        style: TextStyle(color: Color(0xFF606268), fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _Receipt extends StatelessWidget {
  const _Receipt(this.check);

  final RecheckResult check;

  @override
  Widget build(BuildContext context) {
    final local = check.checkedAt.toLocal();
    final date = MaterialLocalizations.of(context).formatMediumDate(local);
    final time = TimeOfDay.fromDateTime(local).format(context);
    final count = check.litterCount;
    final (label, icon) = _choices[check.outcome] ?? _choices['unknown']!;
    return Semantics(
      liveRegion: true,
      child: ListTile(
        tileColor: _softGrey,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        leading: Icon(icon, color: Colors.black),
        title: Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: Colors.black,
          ),
        ),
        subtitle: Text(
          'Checked $date at $time${count == null ? '' : '\nLitter count · $count'}',
        ),
      ),
    );
  }
}

class _RecheckForm extends StatefulWidget {
  const _RecheckForm({
    super.key,
    required this.onSave,
    required this.isCurrent,
  });

  final Future<void> Function(String, int?) onSave;
  final bool Function() isCurrent;

  @override
  State<_RecheckForm> createState() => _RecheckFormState();
}

class _RecheckFormState extends State<_RecheckForm> {
  String? _outcome;
  String _count = '';
  bool _saving = false;
  String? _error;
  RecheckResult? _saved;

  Future<void> _save() async {
    if (_saving || _saved != null || !widget.isCurrent()) return;
    final outcome = _outcome;
    if (outcome == null) {
      setState(() => _error = 'Choose a result first.');
      return;
    }
    final count = int.tryParse(_count, radix: 10);
    if (_count.isNotEmpty &&
        (count == null || !RegExp(r'^[0-9]+$').hasMatch(_count))) {
      setState(
        () => _error =
            'Enter a whole number of 0 or more, or leave the count blank.',
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _saving = true;
    });
    try {
      await widget.onSave(outcome, count);
      if (!mounted || !widget.isCurrent()) return;
      setState(
        () => _saved = (
          outcome: outcome,
          litterCount: count,
          checkedAt: DateTime.now(),
        ),
      );
    } catch (error) {
      if (!mounted || !widget.isCurrent()) return;
      setState(() {
        _saving = false;
        _error = error is StateError
            ? error.message
            : 'Couldn’t save the recheck. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_saved case final result?) return _Receipt(result);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _MissingCheck(),
        const Text(
          'After the next break, check this spot before the next cleanup.',
          style: TextStyle(color: Colors.black87, fontSize: 16),
        ),
        const SizedBox(height: 24),
        const Text(
          'What did you see?',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 16) / 3;
            final stack =
                width < MediaQuery.textScalerOf(context).scale(15) * 6;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in _choices.entries)
                  SizedBox(
                    width: stack ? constraints.maxWidth : width,
                    child: _choice(entry.key, entry.value, stack),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        const ExcludeSemantics(
          child: Text(
            'Litter count (optional)',
            style: TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: 'Litter count (optional)',
          child: TextField(
            enabled: !_saving,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            cursorColor: Colors.black,
            onChanged: (value) => setState(() {
              _count = value.trim();
              _error = null;
            }),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.tag_rounded, color: Colors.black),
              fillColor: _softGrey,
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide.none,
                borderRadius: BorderRadius.all(Radius.circular(16)),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.black, width: 2),
                borderRadius: BorderRadius.all(Radius.circular(16)),
              ),
            ),
          ),
        ),
        if (_error case final message?)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: const TextStyle(color: AppColors.alert),
              ),
            ),
          ),
        const SizedBox(height: 24),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: _yellow,
            foregroundColor: Colors.black,
            shape: const StadiumBorder(),
            textStyle: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving…' : 'Save recheck'),
        ),
      ],
    );
  }

  Widget _choice(String value, (String, IconData) choice, bool stack) {
    final selected = _outcome == value;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: Colors.black,
          backgroundColor: selected ? _yellow : _softGrey,
          side: selected ? const BorderSide(width: 2) : BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
          textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
        ),
        onPressed: _saving
            ? null
            : () => setState(() {
                  _outcome = value;
                  _error = null;
                }),
        child: Wrap(
          direction: stack ? Axis.horizontal : Axis.vertical,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [Icon(choice.$2, size: 26), Text(choice.$1)],
        ),
      ),
    );
  }
}
