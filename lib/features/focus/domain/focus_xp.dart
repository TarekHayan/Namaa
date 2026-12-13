import 'dart:math';

/// The most Focus XP one local date can earn. The server applies the same
/// cap and is the authority (`apply_focus_session_v1`, migration 0018).
const int kFocusDailyXpCap = 120;

/// The XP of a completed session of [minutes], before the daily cap. The
/// server's `focus_session_xp_v1` uses the same integer rule, and both are
/// tested with the vectors in test/fixtures/focus/xp_vectors.json.
int focusSessionXp(int minutes) => max(5, (6 * minutes + 5) ~/ 10);

/// The XP of a session of [minutes] on a local date that already has
/// [alreadyAwarded] Focus XP. It can be 0.
int cappedFocusXp(int minutes, int alreadyAwarded) =>
    min(focusSessionXp(minutes), max(0, kFocusDailyXpCap - alreadyAwarded));
