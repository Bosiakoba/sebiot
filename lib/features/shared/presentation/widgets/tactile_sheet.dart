import 'package:material_ui/material_ui.dart';

import '../../../../app/strings.dart';
import '../../../../app/theme/tokens.dart';
import '../../../../core/time_format.dart';
import '../../../../domain/entities/schedule.dart';
import 'theme_access.dart';

/// Presents a sculpted obsidian bottom sheet with rounded 28 dp top corners,
/// subtle hairline rim, safe keyboard padding, and custom drag handle.
Future<T?> showTactileSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
  bool enableDrag = true,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  isDismissible: isDismissible,
  enableDrag: enableDrag,
  showDragHandle: false,
  backgroundColor: context.colors.surface.withValues(alpha: 0),
  elevation: 0,
  builder: (c) => _TactileSheetShell(child: builder(c)),
);

class _TactileSheetShell extends StatelessWidget {
  const _TactileSheetShell({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: c.surfaceContainerLowest,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(Radii.sheet),
          ),
          border: Border(
            top: BorderSide(color: c.outlineVariant, width: Sizes.hairline),
            left: BorderSide(color: c.outlineVariant, width: Sizes.hairline),
            right: BorderSide(color: c.outlineVariant, width: Sizes.hairline),
          ),
          boxShadow: [
            BoxShadow(
              color: context.tactile.dockShadow,
              blurRadius: Sizes.dockBlur,
              offset: const Offset(0, -Space.xs),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                Space.lg,
                Space.smd,
                Space.lg,
                Space.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: Sizes.sheetHandleWidth,
                      height: Sizes.sheetHandleHeight,
                      decoration: BoxDecoration(
                        color: c.outlineVariant,
                        borderRadius: BorderRadius.circular(Radii.chip),
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.md),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reusable header inside a tactile bottom sheet: glowing icon orb, title,
/// and optional subtitle.
class TactileSheetHeader extends StatelessWidget {
  const TactileSheetHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.accentColor,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final accent = accentColor ?? context.colors.primary;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Container(
            width: Sizes.sheetIconOrb,
            height: Sizes.sheetIconOrb,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: Emphasis.subtle),
              border: Border.all(
                color: accent.withValues(alpha: Emphasis.disabled),
                width: Sizes.hairline,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: Emphasis.faint * 2),
                  blurRadius: Space.md,
                ),
              ],
            ),
            child: Icon(icon, color: accent, size: Sizes.iconLg),
          ),
          const SizedBox(width: Space.md),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.text.titleLarge),
              if (subtitle != null) ...[
                const SizedBox(height: Space.xs),
                Text(
                  subtitle!,
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Bespoke 24-hour tactile time-picker bottom sheet (replaces stock Material
/// showTimePicker dialog).
Future<TimeOfDayValue?> showTactileTimePickerSheet(
  BuildContext context, {
  required String title,
  required TimeOfDayValue initial,
}) => showTactileSheet<TimeOfDayValue>(
  context: context,
  builder: (_) => _TimePickerSheetBody(title: title, initial: initial),
);

class _TimePickerSheetBody extends StatefulWidget {
  const _TimePickerSheetBody({required this.title, required this.initial});
  final String title;
  final TimeOfDayValue initial;

  @override
  State<_TimePickerSheetBody> createState() => _TimePickerSheetBodyState();
}

class _TimePickerSheetBodyState extends State<_TimePickerSheetBody> {
  late int _hour = widget.initial.hour;
  late int _minute = widget.initial.minute;
  late final FixedExtentScrollController _hourCtl =
      FixedExtentScrollController(initialItem: widget.initial.hour);
  late final FixedExtentScrollController _minCtl = FixedExtentScrollController(
    initialItem: widget.initial.minute,
  );

  @override
  void dispose() {
    _hourCtl.dispose();
    _minCtl.dispose();
    super.dispose();
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int count,
    required int selected,
    required ValueChanged<int> onChanged,
  }) => SizedBox(
    height: Sizes.pickerWheelHeight,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          height: Sizes.pickerItemExtent,
          decoration: BoxDecoration(
            color: context.colors.primaryContainer.withValues(
              alpha: Emphasis.rim,
            ),
            borderRadius: BorderRadius.circular(Radii.control),
            border: Border.all(
              color: context.colors.primary.withValues(alpha: Emphasis.disabled),
              width: Sizes.hairline,
            ),
          ),
        ),
        ListWheelScrollView.useDelegate(
          controller: controller,
          itemExtent: Sizes.pickerItemExtent,
          physics: const FixedExtentScrollPhysics(),
          perspective: 0.003,
          diameterRatio: 1.4,
          onSelectedItemChanged: onChanged,
          childDelegate: ListWheelChildBuilderDelegate(
            childCount: count,
            builder: (context, index) {
              final active = index == selected;
              return Center(
                child: Text(
                  index.toString().padLeft(2, '0'),
                  style: context.readings.readingSmall.copyWith(
                    color: active
                        ? context.colors.onSurface
                        : context.colors.onSurfaceVariant.withValues(
                            alpha: Emphasis.disabled,
                          ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TactileSheetHeader(
        icon: Icons.schedule_rounded,
        title: widget.title,
        subtitle: AppTime.hourMinute(_hour, _minute),
      ),
      const SizedBox(height: Space.lg),
      Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Text(TimerStrings.hours, style: context.readings.label),
                const SizedBox(height: Space.xs),
                _wheel(
                  controller: _hourCtl,
                  count: 24,
                  selected: _hour,
                  onChanged: (v) => setState(() => _hour = v),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: Space.lg),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.sm),
              child: Text(
                TimerStrings.colon,
                style: context.readings.readingUnit.copyWith(
                  color: context.colors.primary,
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Text(TimerStrings.minutes, style: context.readings.label),
                const SizedBox(height: Space.xs),
                _wheel(
                  controller: _minCtl,
                  count: 60,
                  selected: _minute,
                  onChanged: (v) => setState(() => _minute = v),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: Space.lg),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(CommonStrings.cancel),
            ),
          ),
          const SizedBox(width: Space.smd),
          Expanded(
            child: FilledButton(
              onPressed: () =>
                  Navigator.of(context).pop(TimeOfDayValue(_hour, _minute)),
              child: const Text(TimerStrings.confirmTime),
            ),
          ),
        ],
      ),
    ],
  );
}
