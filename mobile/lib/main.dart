import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'app/lang.dart' as lang;
import 'app/native.dart';
import 'ui/root.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // the fonts (OFL) and the music samples (CC0) beside Flutter's own notices in Settings → Software licences
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'IM Fell English',
      'Alegreya Sans',
    ], await rootBundle.loadString('assets/legal/licenses.txt'));
    yield const LicenseEntryWithLineBreaks(
      ['VSCO 2 CE', 'VCSL'],
      'The music and sound effects are rendered from instrument samples by Versilian Studios '
      '(VSCO 2 Community Edition and Versilian Community Sample Library), dedicated to the public domain under CC0 1.0 Universal.',
    );
  });
  await _start();
}

Future<void> _start() async {
  try {
    await App.boot();
    runApp(const VerbariumApp());
  } on FileSystemException {
    lang.code = App.phoneLanguage();
    await Native.ready();
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    lang.tr(
                      'Penyimpanan tidak bisa dibuka.',
                      'Could not open storage.',
                      'No se pudo abrir el almacenamiento.',
                      'Impossible d’ouvrir le stockage.',
                      'Speicher nicht verfügbar.',
                      'Não foi possível abrir o armazenamento.',
                    ),
                  ),
                  TextButton(
                    onPressed: _start,
                    child: Text(
                      lang.tr('Coba lagi', 'Retry', 'Reintentar', 'Réessayer', 'Erneut versuchen', 'Tentar de novo'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
