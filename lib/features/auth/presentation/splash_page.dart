import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../shared/presentation/widgets/brand_mark.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/theme_access.dart';

/// Shown while the session is restored. The redirect takes over after.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final glow = context.tactile.glowActive;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.25),
            radius: 0.9,
            colors: [
              glow.withValues(alpha: Emphasis.glowSoft),
              glow.withValues(alpha: 0),
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FadeSlideIn(order: 0, child: BrandMark()),
              const SizedBox(height: Space.lg),
              FadeSlideIn(
                order: 1,
                child: Text(
                  CommonStrings.appName,
                  style: context.text.titleLarge,
                ),
              ),
              const SizedBox(height: Space.xl),
              const SizedBox(
                width: Sizes.iconLg,
                height: Sizes.iconLg,
                child: CircularProgressIndicator(
                  strokeWidth: Sizes.progressStroke,
                  semanticsLabel: CommonStrings.loading,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
