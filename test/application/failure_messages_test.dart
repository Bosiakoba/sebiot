import 'package:flutter_test/flutter_test.dart';
import 'package:sebiot/app/strings.dart';
import 'package:sebiot/core/failure.dart';

void main() {
  group('U-10 FailureMessages', () {
    test('U-10 every Failure subtype and rejection code has its wording', () {
      final cases = <Failure, String>{
        const NetworkFailure('x'):
            "Can't reach the service. Check your internet connection.",
        const TimeoutFailure('x'):
            'The board did not confirm in time. It may or may not have '
            'switched. The state shown is what the board last reported.',
        const BoardOfflineFailure('x'):
            "The board is offline, so this change can't be sent.",
        const RejectedFailure('x', 'socket_fault'):
            'The board reported a fault on this socket.',
        const RejectedFailure('x', 'invalid_schedule'):
            'The board could not accept this schedule. Check the days and '
            'times.',
        const RejectedFailure('x', 'anything_else'):
            'The board refused this change.',
        const UnauthorisedFailure('x'):
            'Your session has ended. Please sign in again.',
        const ValidationFailure('Enter a name of 1 to 24 characters.'):
            'Enter a name of 1 to 24 characters.',
        const StorageFailure('x'): 'Something went wrong. Please try again.',
        const UnknownFailure('x'): 'Something went wrong. Please try again.',
        const NotFoundFailure('x'): 'Something went wrong. Please try again.',
      };
      cases.forEach((f, text) => expect(FailureMessages.of(f), text));
    });
  });
}
