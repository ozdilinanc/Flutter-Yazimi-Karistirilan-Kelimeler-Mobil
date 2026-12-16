import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Checks Google Play for an available flexible app update on Android and
/// prompts the user cleanly without blocking app usage.
class AppUpdateService {
  AppUpdateService._();
  static final AppUpdateService instance = AppUpdateService._();

  static const _channel = MethodChannel('com.asimptot.dogru_yazim/update');

  bool _checkedThisLaunch = false;
  BuildContext? _context;

  bool get _isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> checkAndPrompt(BuildContext context) async {
    _context = context;
    if (!_isAndroid || _checkedThisLaunch) return;
    _checkedThisLaunch = true;

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onUpdateDownloaded') {
        _showDownloadedPrompt();
      }
    });

    try {
      final available = await _channel.invokeMethod<bool>('checkForUpdate') ?? false;
      if (!available || !context.mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 8),
            content: const Text('Yeni güncelleme hazır.'),
            action: SnackBarAction(
              label: 'Güncelle',
              onPressed: _startFlexibleUpdate,
            ),
          ),
        );
    } on MissingPluginException {
      // Tests or non-Android embedders without the channel.
    } on PlatformException {
      // Ignore transient Play Core errors; never disrupt the user.
    }
  }

  Future<void> _startFlexibleUpdate() async {
    try {
      await _channel.invokeMethod<bool>('startFlexibleUpdate');
    } on MissingPluginException {
      // Ignore
    } on PlatformException {
      // Ignore
    }
  }

  void _showDownloadedPrompt() {
    final ctx = _context;
    if (ctx == null || !ctx.mounted) return;
    ScaffoldMessenger.of(ctx)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 15),
          content: const Text('Güncelleme indirildi.'),
          action: SnackBarAction(
            label: 'Yeniden başlat',
            onPressed: () {
              try {
                _channel.invokeMethod<bool>('completeUpdate');
              } on Exception {
                // Ignore
              }
            },
          ),
        ),
      );
  }
}
