import 'package:material_ui/material_ui.dart';

import '../../../../app/strings.dart';
import '../../../../app/theme/tokens.dart';

/// Centred progress with the semantic label "Loading".
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Center(
    child: CircularProgressIndicator(
      strokeWidth: Sizes.progressStroke,
      semanticsLabel: CommonStrings.loading,
    ),
  );
}
