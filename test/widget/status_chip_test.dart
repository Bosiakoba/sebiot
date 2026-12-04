import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sebiot/features/shared/presentation/widgets/status_chip.dart';

import '../support/themed.dart';

void main() {
  group('W-02 StatusChip', () {
    for (final kind in StatusKind.values) {
      testWidgets('W-02 ${kind.name} shows an icon and a word', (tester) async {
        await pumpThemed(tester, StatusChip(kind: kind, label: 'Word'));
        expect(find.text('Word'), findsOneWidget);
        final hasIcon = find.byType(Icon).evaluate().isNotEmpty;
        final hasSpinner = find
            .byType(CircularProgressIndicator)
            .evaluate()
            .isNotEmpty;
        expect(hasIcon || hasSpinner, isTrue, reason: 'never colour alone');
        if (kind == StatusKind.pending) expect(hasSpinner, isTrue);
      });
    }
  });
}
