import 'package:equatable/equatable.dart';

import '../../core/constants.dart';
import '../../core/failure.dart';
import '../../core/result.dart';
import '../value_objects/watt_hours.dart';

/// One block of a tariff.
final class TariffBlock extends Equatable {
  /// Creates a block.
  const TariffBlock({required this.upTo, required this.rateMicroCedisPerKwh});

  /// Upper limit within one month; null for the last block.
  final WattHours? upTo;

  /// Rate in micro-cedis per kWh.
  final int rateMicroCedisPerKwh;

  @override
  List<Object?> get props => [upTo, rateMicroCedisPerKwh];
}

/// Why a tariff is invalid. The presentation layer words each one.
enum TariffIssue {
  /// Name empty or too long.
  name,

  /// No blocks, or too many.
  blockCount,

  /// A negative rate.
  negativeRate,

  /// A limit of zero.
  zeroLimit,

  /// Limits do not strictly increase.
  limitsNotIncreasing,

  /// A block other than the last has no limit, or the last has one.
  unboundedPlacement,
}

/// The owner's electricity tariff.
final class Tariff extends Equatable {
  const Tariff._({
    required this.name,
    required this.setAtUtc,
    required this.blocks,
  });

  /// Tariff name, for example "Residential".
  final String name;

  /// When it was set.
  final DateTime setAtUtc;

  /// At least one; limits strictly increase; only the last is unbounded.
  final List<TariffBlock> blocks;

  /// True when there is one unbounded block.
  bool get isSingleRate => blocks.length == 1;

  /// Checks the fields and returns the first issue, or null if valid.
  static TariffIssue? check({
    required String name,
    required List<TariffBlock> blocks,
  }) {
    final trimmed = name.trim();
    if (trimmed.length < kTariffNameMinLength ||
        trimmed.length > kTariffNameMaxLength) {
      return TariffIssue.name;
    }
    if (blocks.isEmpty || blocks.length > kMaxTariffBlocks) {
      return TariffIssue.blockCount;
    }
    int? previous;
    for (var i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      if (b.rateMicroCedisPerKwh < 0) return TariffIssue.negativeRate;
      final isLast = i == blocks.length - 1;
      final limit = b.upTo?.value;
      if (isLast != (limit == null)) return TariffIssue.unboundedPlacement;
      if (limit != null) {
        if (limit <= 0) return TariffIssue.zeroLimit;
        if (previous != null && limit <= previous) {
          return TariffIssue.limitsNotIncreasing;
        }
        previous = limit;
      }
    }
    return null;
  }

  /// Validates and builds a tariff, or returns a [ValidationFailure] whose
  /// message is the [TariffIssue] name.
  static Result<Tariff> create({
    required String name,
    required DateTime setAtUtc,
    required List<TariffBlock> blocks,
  }) {
    final issue = check(name: name, blocks: blocks);
    if (issue != null) return Err(ValidationFailure(issue.name));
    return Ok(
      Tariff._(
        name: name.trim(),
        setAtUtc: setAtUtc,
        blocks: List.unmodifiable(blocks),
      ),
    );
  }

  @override
  List<Object?> get props => [name, setAtUtc, blocks];
}
