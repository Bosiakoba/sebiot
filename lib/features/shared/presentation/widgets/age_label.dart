import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/strings.dart';
import '../../../../app/theme/tokens.dart';
import '../../../../core/constants.dart';
import '../../../../core/time_format.dart';
import '../../providers.dart';
import 'theme_access.dart';

/// "Updated 12 s ago", plus "last known" when the data is not live.
/// Refreshes its own text every 15 seconds.
class AgeLabel extends ConsumerStatefulWidget {
  const AgeLabel({super.key, required this.atUtc, required this.live});

  final DateTime? atUtc;
  final bool live;

  @override
  ConsumerState<AgeLabel> createState() => _AgeLabelState();
}

class _AgeLabelState extends ConsumerState<AgeLabel> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(kAgeLabelRefreshEvery, (_) {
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
    final at = widget.atUtc;
    if (at == null) return const SizedBox.shrink();
    final age = AppTime.age(ref.read(clockProvider).nowUtc().difference(at));
    final text = widget.live
        ? CommonStrings.updated(age)
        : CommonStrings.lastKnownAge(age);
    final color = widget.live
        ? context.colors.onSurfaceVariant
        : context.status.pending;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          widget.live ? Icons.sensors_rounded : Icons.history_rounded,
          size: Sizes.iconXs,
          color: color,
        ),
        const SizedBox(width: Space.xs),
        Flexible(
          child: Text(
            text,
            style: context.text.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
