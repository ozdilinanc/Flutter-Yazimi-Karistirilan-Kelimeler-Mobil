import 'package:audioplayers/audioplayers.dart';
import '../../data/datasources/preferences_data_source.dart';

/// Short feedback sounds for right and wrong answers. Mixes with whatever
/// the user is already playing instead of pausing it.
class SoundService {
  SoundService._();
  static final instance = SoundService._();

  final _prefs = PreferencesDataSource();
  // Created on first use, so code that never plays a sound (tests, a muted
  // app) never touches the audio plugin.
  late final _correct = AudioPlayer();
  late final _wrong = AudioPlayer();
  bool _enabled = true;
  bool get enabled => _enabled;

  Future<void> initialize() async {
    _enabled = await _prefs.getSoundEnabled();
    try {
      await AudioPlayer.global.setAudioContext(AudioContextConfig(
        focus: AudioContextConfigFocus.mixWithOthers,
      ).build());
      await _correct.setReleaseMode(ReleaseMode.stop);
      await _wrong.setReleaseMode(ReleaseMode.stop);
      await _correct.setSource(AssetSource('sounds/correct.wav'));
      await _wrong.setSource(AssetSource('sounds/wrong.wav'));
    } catch (_) {
      // No audio device: stay silent rather than break the app.
    }
  }

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    await _prefs.setSoundEnabled(value);
  }

  void play(bool correct) {
    if (!_enabled) return;
    final player = correct ? _correct : _wrong;
    player.stop().then((_) => player.resume()).catchError((_) {});
  }
}
