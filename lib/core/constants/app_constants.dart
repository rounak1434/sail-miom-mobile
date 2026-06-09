// App-wide constants.

/// How long a downloaded drawing stays usable offline before it is expired and
/// must be re-downloaded (re-authenticated). Implements the tender's
/// "time-limited secure access to downloaded drawings".
const int kDrawingCacheTTLDays = 7;
