import 'package:flutter_test/flutter_test.dart';
import 'package:resimilar_challenge/domain/account/account_state.dart';

void main() {
  group('findDestination', () {
    test('maps server states without deriving business values', () {
      expect(
        findDestination(
          const AccountState('suggestion', {}),
          online: true,
          hasCachedSuggestion: false,
        ),
        FindDestination.suggestion,
      );
      expect(
        findDestination(
          const AccountState('pending_step', {
            'pending': {'step': 'step2'},
          }),
          online: true,
          hasCachedSuggestion: false,
        ),
        FindDestination.step2,
      );
      expect(
        findDestination(
          const AccountState('pending_step', {
            'pending': {'step': 'reasons'},
          }),
          online: true,
          hasCachedSuggestion: false,
        ),
        FindDestination.reasons,
      );
      expect(
        findDestination(
          const AccountState('wait_next_round', {}),
          online: true,
          hasCachedSuggestion: false,
        ),
        FindDestination.waitNext,
      );
      expect(
        findDestination(
          const AccountState('wait_recovery', {}),
          online: true,
          hasCachedSuggestion: false,
        ),
        FindDestination.waitRecovery,
      );
      expect(
        findDestination(
          const AccountState('wait_waitlist', {}),
          online: true,
          hasCachedSuggestion: false,
        ),
        FindDestination.waitlist,
      );
      expect(
        findDestination(
          const AccountState('lock_connection', {}),
          online: true,
          hasCachedSuggestion: false,
        ),
        FindDestination.locked,
      );
    });

    test(
      'uses cached suggestion offline and shows full-screen offline state without cache',
      () {
        const state = AccountState('suggestion', {});
        expect(
          findDestination(state, online: false, hasCachedSuggestion: true),
          FindDestination.suggestion,
        );
        expect(
          findDestination(state, online: false, hasCachedSuggestion: false),
          FindDestination.offline,
        );
      },
    );
  });
}
