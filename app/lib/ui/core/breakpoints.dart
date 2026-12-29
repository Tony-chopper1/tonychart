/// Window-width breakpoints for adaptive layouts across mobile and desktop.
abstract final class Breakpoints {
  /// Compact single-pane layout (phones, narrow windows).
  static const double compact = 680;

  /// Two-pane layout (chat list + active conversation).
  static const double medium = 1080;

  /// Three-pane desktop layout (navigation rail + list + chat + optional info drawer).
  static const double expanded = 1280;
}
