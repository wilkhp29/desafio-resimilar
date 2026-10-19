class AccountState {
  const AccountState(this.state, this.data);
  final String state;
  final Map<String, dynamic> data;

  factory AccountState.fromJson(Map<String, dynamic> json) =>
      AccountState(json['state'] as String? ?? 'unknown', json);
}

enum FindDestination {
  suggestion,
  step2,
  reasons,
  waitNext,
  waitRecovery,
  waitlist,
  locked,
  offline,
  unknown,
}

FindDestination findDestination(
  AccountState state, {
  required bool online,
  required bool hasCachedSuggestion,
}) {
  if (!online && !hasCachedSuggestion) return FindDestination.offline;
  return switch (state.state) {
    'suggestion' => FindDestination.suggestion,
    'pending_step' =>
      state.data['pending']?['step'] == 'step2'
          ? FindDestination.step2
          : FindDestination.reasons,
    'wait_next_round' => FindDestination.waitNext,
    'wait_recovery' => FindDestination.waitRecovery,
    'wait_waitlist' => FindDestination.waitlist,
    'lock_connection' => FindDestination.locked,
    _ => FindDestination.unknown,
  };
}
