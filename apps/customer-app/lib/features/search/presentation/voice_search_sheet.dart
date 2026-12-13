import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';

/// One recognizer for the app: initialising it twice is wasted time.
final SpeechToText _speech = SpeechToText();

/// True while the panel is up. The native iOS tab bar draws over Flutter
/// sheets, so it hides itself meanwhile.
final voiceSearchOpen = ValueNotifier<bool>(false);

/// Looked up once: asking for every language on each tap delayed the start.
String? _cachedLocaleId;

/// Indian English reads local names better than the US default.
Future<String?> _localeId() async {
  if (_cachedLocaleId != null) return _cachedLocaleId;
  final system = await _speech.systemLocale();
  var id = system?.localeId;
  if (id != null && id.startsWith('en')) {
    for (final locale in await _speech.locales()) {
      if (locale.localeId.replaceAll('-', '_') == 'en_IN') {
        id = locale.localeId;
        break;
      }
    }
  }
  return _cachedLocaleId = id;
}

/// Listens to the user and returns what they said, or null if they cancelled.
///
/// The system asks for microphone and speech permission on the first use.
class VoiceSearchSheet extends StatefulWidget {
  const VoiceSearchSheet({super.key});

  /// Gets the recognizer ready ahead of the first tap, so the first words
  /// aren't lost. Does nothing until permission is granted: it never prompts.
  static Future<void> warmUp() async {
    try {
      if (!await _speech.hasPermission) return;
      if (await _speech.initialize()) await _localeId();
    } catch (_) {
      // The sheet reports problems when it is opened.
    }
  }

  static Future<String?> show(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    voiceSearchOpen.value = true;
    return showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (_) => const VoiceSearchSheet(),
    );
  }

  @override
  State<VoiceSearchSheet> createState() => _VoiceSearchSheetState();
}

enum _Phase { starting, listening, heard, noSpeech, denied, unavailable }

class _VoiceSearchSheetState extends State<VoiceSearchSheet>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  _Phase _phase = _Phase.starting;
  String _words = '';
  Timer? _closeTimer;
  Timer? _silenceTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _closeTimer?.cancel();
    _silenceTimer?.cancel();
    _speech
      ..statusListener = null
      ..errorListener = null
      ..cancel();
    _pulse.dispose();
    // After this frame: listeners can't rebuild while the tree is torn down.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => voiceSearchOpen.value = false,
    );
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back from Settings: try again with the new permission.
    if (state == AppLifecycleState.resumed && _phase == _Phase.denied) {
      _start();
    }
  }

  Future<void> _start() async {
    _setPhase(_Phase.starting);
    _words = '';
    _silenceTimer?.cancel();
    try {
      final ready = await _speech.initialize();
      if (!mounted) return;
      if (!ready) {
        final allowed = await _speech.hasPermission;
        if (!mounted) return;
        _setPhase(allowed ? _Phase.unavailable : _Phase.denied);
        return;
      }
      _speech
        ..statusListener = _onStatus
        ..errorListener = ((_) => _finish(failed: true));
      final localeId = await _localeId();
      if (!mounted) return;
      await _speech.listen(
        onResult: (result) {
          // Words can arrive before `listen` returns; don't drop them.
          if (!mounted || !_isHearing) return;
          setState(() => _words = result.recognizedWords);
          if (result.finalResult) {
            _finish(failed: true);
          } else if (_words.trim().isNotEmpty) {
            // Search soon after the shopper stops talking.
            _silenceTimer?.cancel();
            _silenceTimer = Timer(
              const Duration(milliseconds: 1300),
              () => _finish(failed: true),
            );
          }
        },
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.search,
          cancelOnError: true,
          localeId: localeId,
          // Time to start talking; the end of speech is timed above.
          pauseFor: const Duration(seconds: 5),
          listenFor: const Duration(seconds: 15),
        ),
      );
      // A quick speaker may already have finished.
      if (!mounted || _phase != _Phase.starting) return;
      _setPhase(_Phase.listening);
      unawaited(HapticFeedback.lightImpact());
    } on Exception {
      if (mounted) _setPhase(_Phase.unavailable);
    }
  }

  void _onStatus(String status) {
    if (status == SpeechToText.doneStatus) _finish();
  }

  bool get _isHearing =>
      _phase == _Phase.starting || _phase == _Phase.listening;

  /// Sends the words back, or offers another try when nothing was heard.
  /// While still starting, only [failed] or heard words end the attempt, so a
  /// late "done" from the previous one is ignored.
  void _finish({bool failed = false}) {
    if (!mounted || !_isHearing) return;
    final words = _words.trim();
    if (_phase == _Phase.starting && words.isEmpty && !failed) return;
    _silenceTimer?.cancel();
    if (words.isEmpty) {
      _setPhase(_Phase.noSpeech);
      return;
    }
    _setPhase(_Phase.heard);
    unawaited(HapticFeedback.mediumImpact());
    unawaited(_speech.stop());
    // Just long enough to see the tick.
    _closeTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) Navigator.of(context).pop(words);
    });
  }

  void _setPhase(_Phase phase) {
    setState(() => _phase = phase);
    if (phase == _Phase.listening) {
      _pulse.repeat();
    } else {
      _pulse.reset();
    }
  }

  void _onMicTap() {
    switch (_phase) {
      case _Phase.listening:
        _finish();
      case _Phase.noSpeech || _Phase.unavailable:
        _start();
      case _Phase.denied:
        openAppSettings();
      case _Phase.starting || _Phase.heard:
        break;
    }
  }

  String get _title => switch (_phase) {
    _Phase.starting => 'Getting ready…',
    _Phase.listening => _words.isEmpty ? 'Listening…' : _words,
    _Phase.heard => _words,
    _Phase.noSpeech => 'Didn’t catch that',
    _Phase.denied => 'Microphone access is off',
    _Phase.unavailable => 'Voice search isn’t available',
  };

  String get _hint => switch (_phase) {
    _Phase.starting => '',
    _Phase.listening =>
      _words.isEmpty ? 'Speak now: a product, shop or place' : 'Tap to search',
    _Phase.heard => 'Searching…',
    _Phase.noSpeech => 'Tap the mic and try again',
    _Phase.denied => 'Allow Microphone and Speech Recognition in Settings',
    _Phase.unavailable => 'Check your connection and tap to retry',
  };

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final ringArea = r.rw(128);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filled(
          key: const Key('voice-search-close'),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Close voice search',
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.navy,
            minimumSize: const Size.square(48),
          ),
          icon: const Icon(LucideIcons.x),
        ),
        VGapPx(12),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(r.rw(24))),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(24),
                r.rh(28),
                r.rw(24),
                r.rh(12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(19),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  VGapPx(6),
                  Text(
                    _hint,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(13),
                      color: AppColors.textSecondary,
                    ),
                  ),
                  VGapPx(8),
                  SizedBox.square(
                    dimension: ringArea,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (_phase == _Phase.listening)
                          for (final offset in const [0.0, 0.5])
                            _PulseRing(
                              animation: _pulse,
                              offset: offset,
                              from: r.rw(64),
                              to: ringArea,
                            ),
                        _micButton(r.rw(64)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _micButton(double size) {
    final (icon, color, label) = switch (_phase) {
      _Phase.heard => (LucideIcons.check, AppColors.success, 'Heard'),
      _Phase.denied => (LucideIcons.settings, AppColors.navy, 'Open Settings'),
      _Phase.listening => (
        LucideIcons.mic,
        AppColors.brandOrange,
        'Stop listening',
      ),
      _ => (LucideIcons.mic, AppColors.navy, 'Start listening'),
    };
    return Semantics(
      button: true,
      label: label,
      child: Material(
        key: const Key('voice-search-mic'),
        color: color,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _onMicTap,
          child: SizedBox.square(
            dimension: size,
            child: Icon(icon, size: size * 0.42, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// A ring that grows out from the mic and fades while we listen.
class _PulseRing extends StatelessWidget {
  const _PulseRing({
    required this.animation,
    required this.offset,
    required this.from,
    required this.to,
  });

  final Animation<double> animation;
  final double offset;
  final double from;
  final double to;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = (animation.value + offset) % 1;
        final size = from + (to - from) * t;
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.brandOrange.withValues(alpha: 0.5 * (1 - t)),
              width: 1.5,
            ),
          ),
        );
      },
    );
  }
}
