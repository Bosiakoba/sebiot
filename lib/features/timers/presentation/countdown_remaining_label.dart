import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../../core/constants.dart';
import '../../../core/time_format.dart';
import '../../../domain/entities/schedule.dart';
import '../../../domain/entities/socket_unit.dart';
import '../../shared/presentation/widgets/status_chip.dart';
import '../../shared/presentation/widgets/theme_access.dart';
import '../../shared/providers.dart';

/// Live ticking remaining time for a countdown, recomputed every second from
/// the local clock so it keeps counting offline. At zero it reads "Ending"
/// until the board confirms the switch.
class CountdownRemainingLabel extends ConsumerStatefulWidget {
  const CountdownRemainingLabel({
    super.key,
    required this.countdown,
    this.showIcon = true,
  });

  final Countdown countdown;
  final bool showIcon;

  @override
  ConsumerState<CountdownRemainingLabel> createState() =>
      _CountdownRemainingLabelState();
}

class _CountdownRemainingLabelState
    extends ConsumerState<CountdownRemainingLabel> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(kCountdownTick, (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.countdown.endsAtUtc.difference(
      ref.read(clockProvider).nowUtc(),
    );
    if (left <= Duration.zero) {
      return const StatusChip(
        kind: StatusKind.pending,
        label: TimerStrings.ending,
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showIcon) ...[
          Icon(
            Icons.timer_outlined,
            size: Sizes.iconSm,
            color: context.colors.primary,
          ),
          const SizedBox(width: Space.xs),
        ],
        Flexible(
          child: Text(
            TimerStrings.turnsIn(
              widget.countdown.target == SwitchState.on,
              AppTime.clock(left),
            ),
            style: context.readings.readingSmallUnit.copyWith(
              color: context.colors.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
