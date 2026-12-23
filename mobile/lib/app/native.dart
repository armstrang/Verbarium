/// The Android side (MainActivity.kt) on the method channel "verbarium/native": the files folder, the splash
/// hand-over and sound. Every call is safe without Android (tests): it does nothing and returns null.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class Native {
  static const _ch = MethodChannel('verbarium/native');

  /// in tests: replaces the platform
  static bool off = false;

  static Future<T?> _call<T>(String m, [Object? a]) async {
    if (off || kIsWeb || !Platform.isAndroid) return null;
    try {
      return await _ch.invokeMethod<T>(m, a);
    } catch (_) {
      return null;
    }
  }

  static Future<String?> filesDir() => _call<String>('filesDir');
  static Future<void> ready() => _call<void>('ready');
  static Future<void> sfx(String name, double volume) => _call<void>('sfx', {'name': name, 'volume': volume});
  static Future<void> music(bool on, double volume, String track) =>
      _call<void>('music', {'on': on, 'volume': volume, 'track': track});
  static Future<void> openUrl(String url) => _call<void>('openUrl', url);

  /// Dukung Verbarium (Donate.kt, Google Play Billing): the products found on Play with their prices, and how many
  /// earlier purchases were finished just now; null when Play is not there or the products are not set up (the test
  /// APK from GitHub), and then the support page does not appear at all
  static Future<({List<({String id, String price})> items, int done})?> donProducts(List<String> ids) async {
    final s = await _call<String>('donProducts', json.encode(ids));
    if (s == null) return null;
    try {
      final m = json.decode(s) as Map;
      if (m['ok'] != true) return null;
      return (
        items: [for (final e in m['items'] as List) (id: '${(e as Map)['id']}', price: '${e['price']}')],
        done: (m['done'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  /// installed from the Play Store (read on the phone, no network): only then is Dukung Verbarium offered
  static Future<bool> fromPlay() async => await _call<bool>('fromPlay') ?? false;

  /// closes the connection to Google Play when the support page is left
  static Future<void> donEnd() => _call<void>('donEnd');

  /// ok | pending | cancel | error
  static Future<String> donBuy(String id) async => await _call<String>('donBuy', id) ?? 'error';

  /// Cadangan: the system's own file picker writes [text] to a file the learner chooses (Download, Drive, a card).
  /// ok | cancel | error
  static Future<String> backupSave(String name, String text) async =>
      await _call<String>('backupSave', {'name': name, 'text': text}) ?? 'error';

  /// A cancelled picker is silent. Distinguish oversized files from unreadable backups.
  static Future<({String status, String? text})> backupOpen() async {
    final result = await _call<Map>('backupOpen');
    return (status: result?['status'] as String? ?? 'cancel', text: result?['text'] as String?);
  }

  /// asks the practice widget on the home screen to read widget/deck.json again
  static Future<void> widgetRefresh() => _call<void>('widgetRefresh');

  /// the wallpaper's main colours as Android tells them (8.1+, no permission), for the widget's preview; null when it
  /// does not tell. Never kept.
  static Future<List<int>?> wallpaperColors() async {
    final v = await _call<List<Object?>>('wallpaperColors');
    return v?.whereType<int>().map((c) => c & 0xFFFFFFFF).toList();
  }

  /// says [text] aloud with the phone's own voice for [lang] (a BCP-47 tag such as en-GB): 'ok', 'starting' (the
  /// engine wakes up and speaks a moment later), 'nolang' (no voice for it installed), null outside Android
  static Future<String?> speak(String text, String lang, {double rate = 1.0}) =>
      _call<String>('speak', {'text': text, 'lang': lang, 'rate': rate});
  static Future<void> speakStop() => _call<void>('speakStop');

  static void Function(Map<String, dynamic> event)? _sttListener;
  static bool _handlerRegistered = false;

  static void setSttListener(void Function(Map<String, dynamic> event)? listener) {
    _sttListener = listener;
    if (off || kIsWeb || !Platform.isAndroid || _handlerRegistered) return;
    _handlerRegistered = true;
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'sttEvent' && call.arguments is Map) {
        final raw = call.arguments as Map;
        final ev = <String, dynamic>{
          for (final e in raw.entries) '${e.key}': e.value,
        };
        _sttListener?.call(ev);
      }
    });
  }

  /// 'ondevice' | 'offline_legacy' | 'shadow_only'
  static Future<String> sttCapability(String lang) async =>
      await _call<String>('sttCapability', {'lang': lang}) ?? 'shadow_only';

  /// 'ok' | 'denied' | 'unavailable'
  static Future<String> sttStart(String lang) async =>
      await _call<String>('sttStart', {'lang': lang}) ?? 'unavailable';

  static Future<void> sttStop() => _call<void>('sttStop');

  /// Offline shadowing fallback (temp file in cacheDir, wiped on exit)
  static Future<bool> recStart() async => await _call<bool>('recStart') ?? false;
  static Future<bool> recStop() async => await _call<bool>('recStop') ?? false;
  static Future<bool> recPlay() async => await _call<bool>('recPlay') ?? false;
  static Future<void> recClear() => _call<void>('recClear');
}
