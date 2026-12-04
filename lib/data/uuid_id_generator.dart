import 'package:uuid/uuid.dart';

import '../core/id_generator.dart';

/// Random v4 ids for commands and new schedules.
final class UuidIdGenerator implements IdGenerator {
  UuidIdGenerator();
  final _uuid = const Uuid();
  @override
  String next() => _uuid.v4();
}
