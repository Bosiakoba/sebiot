import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/text_styles.dart';
import '../../../../app/theme/tokens.dart';

/// Short access to the theme extensions.
extension ThemeAccess on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  StatusColors get status => Theme.of(this).extension<StatusColors>()!;
  TactileColors get tactile => Theme.of(this).extension<TactileColors>()!;
  ReadingStyles get readings => Theme.of(this).extension<ReadingStyles>()!;
  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);
}
