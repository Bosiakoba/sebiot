import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../shared/presentation/widgets/loading_view.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/theme_access.dart';

/// Shown while the session is restored. Uses the animated 3D socket loader
/// instead of a generic spinner.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final glow = context.tactile.glowActive;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.2),
            radius: 0.9,
            colors: [
              glow.withValues(alpha: Emphasis.glowSoft),
              glow.withValues(alpha: 0),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(Space.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FadeSlideIn(
                    order: 0,
                    child: SocketPulseLoader(
                      size: Sizes.socketStage + Space.lg,
                    ),
                  ),
                  const SizedBox(height: Space.lg),
                  FadeSlideIn(
                    order: 1,
                    child: Text(
                      CommonStrings.appName,
                      textAlign: TextAlign.center,
                      style: context.text.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  FadeSlideIn(
                    order: 2,
                    child: Text(
                      AuthStrings.tagline,
                      textAlign: TextAlign.center,
                      style: context.text.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
