import 'package:material_ui/material_ui.dart';

import '../../../app/strings.dart';
import '../../../app/theme/tokens.dart';
import '../../shared/presentation/widgets/demo_tag.dart';
import '../../shared/presentation/widgets/instrument_card.dart';
import '../../shared/presentation/widgets/motion_primitives.dart';
import '../../shared/presentation/widgets/theme_access.dart';

/// Static help. The steps are placeholders until the firmware's set-up
/// method is decided (master prompt section 16, item 4).
class WifiHelpPage extends StatelessWidget {
  const WifiHelpPage({super.key});

  @override
  Widget build(BuildContext context) {
    final glow = context.tactile.glowActive;
    return Scaffold(
      appBar: AppBar(
        title: const Text(SettingsStrings.wifiTitle),
        actions: const [
          DemoTag(label: CommonStrings.draft),
          SizedBox(width: Space.md),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(Space.md),
        children: [
          FadeSlideIn(
            order: 0,
            child: InstrumentCard(
              highlighted: true,
              glowColor: glow,
              padding: EdgeInsets.zero,
              child: Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.8, -1.0),
                    radius: 1.3,
                    colors: [
                      glow.withValues(alpha: Emphasis.glowSoft),
                      glow.withValues(alpha: 0),
                    ],
                  ),
                ),
                padding: const EdgeInsets.all(Space.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: Sizes.sheetIconOrb,
                      height: Sizes.sheetIconOrb,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.colors.primaryContainer,
                      ),
                      child: Icon(
                        Icons.wifi_rounded,
                        color: context.colors.onPrimaryContainer,
                        size: Sizes.iconLg,
                      ),
                    ),
                    const SizedBox(width: Space.md),
                    Expanded(
                      child: Text(
                        SettingsStrings.wifiIntro,
                        style: context.text.bodyMedium?.copyWith(
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: Space.md),
          FadeSlideIn(
            order: 1,
            child: InstrumentCard(
              child: Column(
                children: [
                  for (final (i, step) in SettingsStrings.wifiSteps.indexed) ...[
                    if (i > 0) ...[
                      const SizedBox(height: Space.md),
                      const Divider(),
                      const SizedBox(height: Space.md),
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: Sizes.numberBadge,
                          height: Sizes.numberBadge,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: context.colors.primaryContainer,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: context.colors.primary.withValues(
                                alpha: Emphasis.disabled,
                              ),
                            ),
                          ),
                          child: Text(
                            (i + 1).toString(),
                            style: context.text.labelLarge?.copyWith(
                              color: context.colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(width: Space.md),
                        Expanded(
                          child: Text(step, style: context.text.bodyMedium),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
