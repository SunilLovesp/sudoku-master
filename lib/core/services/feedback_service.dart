import 'package:flutter/services.dart';

/// Sound and haptic feedback. Implementations decide whether to play based on
/// user settings.
abstract class FeedbackService {
  void tap();
  void error();
  void success();
}

/// Uses built-in platform sounds and haptics (no extra packages required).
class PlatformFeedbackService implements FeedbackService {
  PlatformFeedbackService({required this.soundEnabled, required this.vibrationEnabled});

  final bool Function() soundEnabled;
  final bool Function() vibrationEnabled;

  @override
  void tap() {
    if (soundEnabled()) _ignore(SystemSound.play(SystemSoundType.click));
    if (vibrationEnabled()) _ignore(HapticFeedback.selectionClick());
  }

  @override
  void error() {
    if (soundEnabled()) _ignore(SystemSound.play(SystemSoundType.alert));
    if (vibrationEnabled()) _ignore(HapticFeedback.heavyImpact());
  }

  @override
  void success() {
    if (soundEnabled()) _ignore(SystemSound.play(SystemSoundType.click));
    if (vibrationEnabled()) _ignore(HapticFeedback.mediumImpact());
  }

  /// Platform feedback is best-effort; never let it crash gameplay.
  static void _ignore(Future<void> f) {
    f.catchError((Object _) {});
  }
}

/// No-op implementation (used in tests).
class SilentFeedbackService implements FeedbackService {
  const SilentFeedbackService();
  @override
  void tap() {}
  @override
  void error() {}
  @override
  void success() {}
}
