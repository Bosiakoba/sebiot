import '../../core/result.dart';
import '../entities/reading.dart';
import '../value_objects/watt_hours.dart';

/// History chart bucket sizes.
enum BucketSize {
  /// One hour.
  hour,

  /// One Accra calendar day.
  day,

  /// One Accra calendar month.
  month,
}

/// Whole-board readings.
abstract interface class ReadingRepository {
  /// From cache if offline; the caller checks the age.
  Future<Result<Reading?>> latest();

  /// Energy consumed in [fromUtc, toUtc).
  Future<Result<WattHours>> energyBetween({
    required DateTime fromUtc,
    required DateTime toUtc,
  });

  /// Buckets in [fromUtc, toUtc), oldest first.
  Future<Result<List<ReadingBucket>>> history({
    required DateTime fromUtc,
    required DateTime toUtc,
    required BucketSize size,
  });
}
