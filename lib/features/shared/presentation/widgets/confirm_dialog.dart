import 'package:material_ui/material_ui.dart';

import '../../../../app/strings.dart';
import '../../../../app/theme/tokens.dart';
import 'tactile_sheet.dart';
import 'theme_access.dart';

/// Asks for confirmation in a tactile bottom sheet. Returns true only when
/// confirmed.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final ok = await showTactileSheet<bool>(
    context: context,
    builder: (c) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TactileSheetHeader(
          icon: destructive
              ? Icons.warning_amber_rounded
              : Icons.help_outline_rounded,
          accentColor: destructive ? c.status.fault : c.colors.primary,
          title: title,
          subtitle: body,
        ),
        const SizedBox(height: Space.lg),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(c).pop(false),
                child: const Text(CommonStrings.cancel),
              ),
            ),
            const SizedBox(width: Space.smd),
            Expanded(
              child: FilledButton(
                style: destructive
                    ? FilledButton.styleFrom(
                        backgroundColor: c.status.fault,
                        foregroundColor: c.colors.surfaceContainerLowest,
                      )
                    : null,
                onPressed: () => Navigator.of(c).pop(true),
                child: Text(confirmLabel),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  return ok ?? false;
}
