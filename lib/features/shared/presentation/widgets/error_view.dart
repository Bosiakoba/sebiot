import 'package:material_ui/material_ui.dart';

import '../../../../app/strings.dart';
import '../../../../app/theme/tokens.dart';
import '../../../../core/failure.dart';
import 'theme_access.dart';

/// A failure in words, with "Try again".
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.failure, required this.onRetry});

  final Failure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            failure is NetworkFailure
                ? Icons.cloud_off_rounded
                : Icons.error_outline_rounded,
            size: Sizes.iconXl,
            color: context.status.fault,
          ),
          const SizedBox(height: Space.md),
          Text(
            FailureMessages.of(failure),
            textAlign: TextAlign.center,
            style: context.text.bodyLarge,
          ),
          const SizedBox(height: Space.lg),
          FilledButton.tonal(
            onPressed: onRetry,
            child: const Text(CommonStrings.tryAgain),
          ),
        ],
      ),
    ),
  );
}
