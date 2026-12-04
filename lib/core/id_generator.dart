/// Produces unique ids (command ids). Implemented in the data layer.
abstract interface class IdGenerator {
  String next();
}
