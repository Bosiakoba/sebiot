import '../../core/constants.dart';
import '../../core/failure.dart';
import '../../core/result.dart';
import '../entities/board.dart';
import '../repositories/board_repository.dart';

/// Pairs the board from the code shown during Wi-Fi set-up.
final class PairBoard {
  /// Creates the use case.
  const PairBoard(this._boards);
  final BoardRepository _boards;

  /// Normalises a typed code: removes spaces and upper-cases it.
  static String normalise(String code) =>
      code.replaceAll(RegExp(r'\s+'), '').toUpperCase();

  /// True when [code] has the accepted shape once normalised.
  static bool isValidShape(String code) =>
      RegExp('^[A-Z0-9]{$kPairingCodeMinLength,$kPairingCodeMaxLength}\$')
          .hasMatch(normalise(code));

  /// Validates the shape, then pairs. A bad shape gives a
  /// [ValidationFailure] with message "shape".
  Future<Result<Board>> call(String code) async {
    if (!isValidShape(code)) return const Err(ValidationFailure('shape'));
    return _boards.pair(pairingCode: normalise(code));
  }
}
