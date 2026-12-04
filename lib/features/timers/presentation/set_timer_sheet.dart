import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../domain/entities/socket_unit.dart';
import '../../shared/presentation/widgets/tactile_sheet.dart';
import '../../shared/presentation/widgets/theme_access.dart';

/// Opens the tactile countdown timer bottom sheet. Pops (target, duration).
/// When [currentState] is known (on or off), the target is automatically set
/// to the opposite state so only the valid action is shown.
Future<(SwitchState, Duration)?> showSetTimerSheet(
  BuildContext context, {
  required String socketName,
  required SwitchState currentState,
}) => showTactileSheet<(SwitchState, Duration)>(
  context: context,
  builder: (_) =>
      SetTimerSheet(socketName: socketName, currentState: currentState),
);

/// Picks a target state (when unknown) and a duration. Pops (target, duration).
class SetTimerSheet extends StatefulWidget {
  const SetTimerSheet({
    super.key,
    required this.socketName,
    required this.currentState,
  });

  final String socketName;
  final SwitchState currentState;

  @override
  State<SetTimerSheet> createState() => _SetTimerSheetState();
}

class _SetTimerSheetState extends State<SetTimerSheet> {
  static const _presets = [
    (TimerStrings.min15, Duration(minutes: 15)),
    (TimerStrings.min30, Duration(minutes: 30)),
    (TimerStrings.hour1, Duration(hours: 1)),
    (TimerStrings.hour2, Duration(hours: 2)),
  ];
  static const _maxHours = 23;
  static const _maxMinutes = 59;

  late SwitchState _target = switch (widget.currentState) {
    SwitchState.off => SwitchState.on,
    SwitchState.on || SwitchState.unknown => SwitchState.off,
  };
  Duration? _preset = const Duration(minutes: 30);
  final _hoursCtl = TextEditingController(text: '0');
  final _minutesCtl = TextEditingController(text: '30');

  @override
  void dispose() {
    _hoursCtl.dispose();
    _minutesCtl.dispose();
    super.dispose();
  }

  bool get _canChooseTarget => widget.currentState == SwitchState.unknown;

  int? _parseField(String raw, int max) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 0;
    final n = int.tryParse(trimmed);
    if (n == null || n < 0 || n > max) return null;
    return n;
  }

  Duration? get _customDuration {
    final h = _parseField(_hoursCtl.text, _maxHours);
    final m = _parseField(_minutesCtl.text, _maxMinutes);
    if (h == null || m == null) return null;
    final d = Duration(hours: h, minutes: m);
    return d > Duration.zero ? d : null;
  }

  Duration? get _duration => _preset ?? _customDuration;

  void _submit() {
    final d = _duration;
    if (d != null) Navigator.of(context).pop((_target, d));
  }

  @override
  Widget build(BuildContext context) {
    final turnsOn = _target == SwitchState.on;
    final duration = _duration;
    final customInvalid = _preset == null && duration == null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TactileSheetHeader(
          icon: Icons.timer_outlined,
          title: TimerStrings.setTimer,
          subtitle: widget.socketName,
        ),
        const SizedBox(height: Space.lg),
        if (_canChooseTarget)
          SegmentedButton<SwitchState>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: SwitchState.off,
                label: Text(TimerStrings.turnOff),
              ),
              ButtonSegment(
                value: SwitchState.on,
                label: Text(TimerStrings.turnOn),
              ),
            ],
            selected: {_target},
            onSelectionChanged: (s) => setState(() => _target = s.first),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.md,
              vertical: Space.smd,
            ),
            decoration: BoxDecoration(
              color: context.colors.primaryContainer.withValues(
                alpha: Emphasis.rim,
              ),
              borderRadius: BorderRadius.circular(Radii.control),
              border: Border.all(
                color: context.colors.primary.withValues(
                  alpha: Emphasis.disabled,
                ),
                width: Sizes.hairline,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  turnsOn
                      ? Icons.power_settings_new_rounded
                      : Icons.power_off_outlined,
                  size: Sizes.iconMd,
                  color: context.colors.primary,
                ),
                const SizedBox(width: Space.sm),
                Text(
                  turnsOn ? TimerStrings.turnOn : TimerStrings.turnOff,
                  style: context.text.titleSmall?.copyWith(
                    color: context.colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: Space.md),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            for (final (label, d) in _presets)
              ChoiceChip(
                label: Text(label),
                selected: _preset == d,
                onSelected: (_) => setState(() => _preset = d),
              ),
            ChoiceChip(
              label: const Text(TimerStrings.custom),
              selected: _preset == null,
              onSelected: (_) => setState(() => _preset = null),
            ),
          ],
        ),
        if (_preset == null) ...[
          const SizedBox(height: Space.md),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _hoursCtl,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  style: context.readings.readingSmall,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  decoration: const InputDecoration(
                    labelText: TimerStrings.hours,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: Space.md),
              Expanded(
                child: TextFormField(
                  controller: _minutesCtl,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  style: context.readings.readingSmall,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  decoration: const InputDecoration(
                    labelText: TimerStrings.minutes,
                  ),
                  onChanged: (_) => setState(() {}),
                  onFieldSubmitted: (_) => _submit(),
                ),
              ),
            ],
          ),
          if (customInvalid) ...[
            const SizedBox(height: Space.sm),
            Text(
              TimerStrings.customDurationError,
              style: context.text.bodySmall?.copyWith(
                color: context.status.fault,
              ),
            ),
          ],
        ],
        const SizedBox(height: Space.lg),
        FilledButton(
          onPressed: duration != null ? _submit : null,
          child: const Text(TimerStrings.startTimer),
        ),
      ],
    );
  }
}
