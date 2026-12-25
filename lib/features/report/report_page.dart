import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/evidence.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import 'camera_preview.dart';
import 'photo_stage.dart';
import 'report_location.dart';
import 'suggestions.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({
    super.key,
    required this.store,
    required this.go,
    this.cameraRequest = 0,
    this.pick = pickEvidence,
    this.locate = locateDevice,
    this.crop = cropEvidence,
    this.suggestions = const Suggestions(),
  });

  final Store store;
  final ValueChanged<int> go;

  /// Increments on an explicit tap, including taps on the already selected tab.
  final int cameraRequest;
  final Future<String?> Function(ImageSource) pick;
  final Future<Pin> Function() locate;
  final Future<String> Function(String) crop;
  final Suggestions suggestions;

  @override
  State<ReportPage> createState() => _ReportPageState();
}

enum _Task { photo, gps, analyze, save }

class _ReportPageState extends State<ReportPage> {
  final _scroll = ScrollController();
  final _title = TextEditingController();
  final _note = TextEditingController();
  Pin get _center => widget.store.parkDemo ? parkPin : samplePin;
  String get _venue =>
      widget.store.parkDemo ? 'Frere Hall, Karachi' : 'Café courtyard';
  late final _lat = TextEditingController(text: _center.lat.toString());
  late final _lng = TextEditingController(text: _center.lng.toString());
  final _map = GlobalKey();
  final _landmark = GlobalKey();
  _Task? _task;
  _Task? _failed;
  String _error = '';
  late String _source = 'Sample pin · $_venue';
  bool _confirmed = false;
  bool _attempted = false;
  String _photo = '';
  Uint8List? _preview;
  String _ai = '';
  bool _analysisUnavailable = false;

  bool get _ready => _task == null;

  @override
  void didUpdateWidget(ReportPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cameraRequest == oldWidget.cameraRequest || !_ready) return;
    // IndexedStack keeps this page mounted through tab changes and app resumes.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_ready) return;
      _scroll.jumpTo(0);
      _pick(ImageSource.camera);
    });
  }

  Pin? get _pin {
    final lat = coordinate(_lat.text, 90);
    final lng = coordinate(_lng.text, 180);
    return lat == null || lng == null ? null : (lat: lat, lng: lng);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _title.dispose();
    _note.dispose();
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  Future<void> _run(_Task task, Future<void> Function() action) async {
    if (!_ready) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _task = task;
      _failed = null;
    });
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      _failed = task;
      if (task == _Task.analyze) _analysisUnavailable = true;
      _error = switch (task) {
        _Task.analyze => '',
        _Task.gps => e is StateError
            ? e.message
            : 'GPS unavailable. Move the pin or type coordinates.',
        _Task.photo => e is StateError
            ? e.message
            : 'Photo unavailable. Try a small JPEG from Gallery.',
        _Task.save => e is StateError
            ? e.message
            : 'Could not save. Check storage and try again.',
      };
    } finally {
      if (mounted) setState(() => _task = null);
    }
  }

  void _replacePhoto(String photo) {
    _scroll.jumpTo(0);
    _preview = photo.isEmpty ? null : base64Decode(photo);
    _photo = photo;
    _ai = '';
    _analysisUnavailable = false;
    _failed = null;
  }

  Future<void> _pick(ImageSource source) => _run(_Task.photo, () async {
        final photo = await widget.pick(source);
        if (mounted && photo != null) _replacePhoto(photo);
      });

  Future<void> _analyze() => _run(_Task.analyze, () async {
        final crop = await widget.crop(_photo);
        if (!mounted) return;
        final consent = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            scrollable: true,
            title: const Text('Send this crop to Gemini?'),
            content: Column(
              children: [
                Image.memory(
                  base64Decode(crop),
                  height: 150,
                  semanticLabel: 'Crop to send',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Only send clean props without people or personal details. Gemini can suggest materials. A person must check safety.',
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Send crop'),
              ),
            ],
          ),
        );
        if (!mounted || consent != true) return;
        final result = await widget.suggestions.analyze(crop);
        if (!mounted) return;
        _ai = result ?? '';
        _analysisUnavailable = result == null;
      });

  void _setPin(Pin value, String source) {
    _lat.text = value.lat.toStringAsFixed(6);
    _lng.text = value.lng.toStringAsFixed(6);
    _source = source;
    _confirmed = false;
    _failed = null;
  }

  Future<void> _gps() => _run(_Task.gps, () async {
        final position =
            await widget.locate().timeout(const Duration(seconds: 15));
        if (mounted) _setPin(position, 'GPS coordinates');
      });

  Future<void> _submit() async {
    if (!_ready) return;
    FocusScope.of(context).unfocus();
    final pin = _pin;
    if (_photo.isEmpty ||
        pin == null ||
        !_confirmed ||
        _title.text.trim().isEmpty) {
      setState(() => _attempted = true);
      if (_photo.isEmpty) {
        _scroll.jumpTo(0);
      } else {
        final target = pin == null || !_confirmed ? _map : _landmark;
        await Scrollable.ensureVisible(target.currentContext!);
      }
      return;
    }
    await _run(_Task.save, () async {
      final id = await widget.store.report(
        title: _title.text.trim(),
        lat: pin.lat,
        lng: pin.lng,
        photo: _photo,
        note: _note.text.trim(),
        ai: _ai,
      );
      if (!mounted) return;
      if (!widget.store.reports.any(
        (r) => r['id'] == id && r['status'] == 'pending',
      )) {
        throw StateError('Report changed. Check Missions before retrying.');
      }
      _title.clear();
      _note.clear();
      _setPin(_center, 'Sample pin · $_venue');
      _attempted = false;
      _replacePhoto('');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved · waiting for review')),
      );
      widget.store.focusMission(id);
      widget.go(2);
    });
  }

  Widget _message(String message) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Semantics(
          liveRegion: true,
          child: Text(message, style: const TextStyle(color: AppColors.alert)),
        ),
      );

  Widget _coordinateField(
    TextEditingController controller,
    String label,
    int limit,
  ) {
    final invalid = coordinate(controller.text, limit.toDouble()) == null;
    return TextField(
      controller: controller,
      enabled: _ready,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      decoration: InputDecoration(
        labelText: label,
        errorText: invalid ? '−$limit to $limit' : null,
        errorMaxLines: 2,
      ),
      onChanged: (_) => setState(() {
        _source = 'Manual coordinates';
        _confirmed = false;
        _failed = null;
      }),
    );
  }

  void _after() {
    final store = widget.store;
    final mission = store.reports
        .where((r) => r['status'] == 'claimed' && r['lead'] == store.userId)
        .firstOrNull;
    if (mission != null) {
      store.focusMission(mission['id'] as String);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Claim a mission to add an after photo.')),
      );
    }
    widget.go(2);
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    return LayoutBuilder(
        builder: (context, bounds) => SingleChildScrollView(
              controller: _scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (preview == null)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight:
                            bounds.maxHeight.clamp(470.0, double.infinity),
                      ),
                      child: CameraPreview(
                        userId: widget.store.userId,
                        pin: _pin == _center ? _venue : _source,
                        onPick: _ready ? _pick : null,
                        onPin: () => Scrollable.ensureVisible(
                            _map.currentContext!,
                            duration: const Duration(milliseconds: 220)),
                        onProfile: () => widget.go(3),
                        onMissions: () => widget.go(2),
                        onAfter: _after,
                        loading: _task == _Task.photo,
                        error: _failed == _Task.photo
                            ? _error
                            : _attempted
                                ? 'Add a photo to submit.'
                                : null,
                      ),
                    )
                  else
                    PhotoStage(
                      preview: preview,
                      loading: _task == _Task.photo,
                      onPick: _ready ? _pick : null,
                      onRemove: _ready
                          ? () => setState(() => _replacePhoto(''))
                          : null,
                    ),
                  _details(context),
                ],
              ),
            ));
  }

  Widget _details(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final lat = _coordinateField(_lat, 'Latitude', 90);
    final lng = _coordinateField(_lng, 'Longitude', 180);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_photo.isNotEmpty && _failed == _Task.photo) _message(_error),
          if (_photo.isNotEmpty) ...[
            const SizedBox(height: 8),
            if (!widget.suggestions.available || _analysisUnavailable)
              Semantics(
                liveRegion: true,
                child: const Text('AI unavailable · review manually'),
              ),
            if (_ai.isNotEmpty)
              Semantics(
                liveRegion: true,
                child: Text(
                  'Possible materials · $_ai\nA reviewer must check the site.',
                ),
              ),
            if (widget.suggestions.available && _ai.isEmpty)
              OutlinedButton.icon(
                icon: const Icon(Icons.recycling_outlined),
                onPressed: _ready ? _analyze : null,
                label: Text(
                  _task == _Task.analyze
                      ? 'Checking materials…'
                      : 'Analyze recyclables',
                ),
              ),
          ],
          const SizedBox(height: 16),
          Wrap(
            key: _map,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Pin the spot', style: theme.titleLarge),
              TextButton.icon(
                onPressed: _ready ? _gps : null,
                icon: const Icon(Icons.my_location_rounded, size: 18),
                label: Text(_task == _Task.gps ? 'Locating…' : 'Use GPS'),
              ),
            ],
          ),
          if (_failed == _Task.gps) _message(_error),
          const SizedBox(height: 4),
          SamplePinMap(
            pin: _pin,
            center: _center,
            onSelect: _ready
                ? (pin) => setState(() => _setPin(pin, 'Sample map pin'))
                : null,
          ),
          const SizedBox(height: 16),
          if (MediaQuery.textScalerOf(context).scale(16) > 20) ...[
            lat,
            const SizedBox(height: 12),
            lng,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: lat),
                const SizedBox(width: 10),
                Expanded(child: lng),
              ],
            ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _confirmed,
            title: const Text('Confirm this pin'),
            subtitle: Text(_source),
            onChanged: _ready && _pin != null
                ? (value) => setState(() => _confirmed = value == true)
                : null,
          ),
          if (_attempted && !_confirmed)
            _message('Choose and confirm a valid location.'),
          const SizedBox(height: 12),
          TextField(
            key: _landmark,
            controller: _title,
            enabled: _ready,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            onChanged: (_) {
              if (_attempted) setState(() {});
            },
            decoration: InputDecoration(
              labelText: 'Landmark',
              hintText: 'e.g. East lobby',
              errorText: _attempted && _title.text.trim().isEmpty
                  ? 'Enter a landmark.'
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            enabled: _ready,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Note (optional)',
              alignLabelWithHint: true,
            ),
          ),
          if (_failed == _Task.save) _message(_error),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _ready ? _submit : null,
            icon: const Icon(Icons.arrow_forward_rounded),
            iconAlignment: IconAlignment.end,
            label: Text(_task == _Task.save ? 'Saving…' : 'Submit report'),
          ),
        ],
      ),
    );
  }
}
