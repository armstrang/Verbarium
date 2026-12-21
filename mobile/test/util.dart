import 'dart:io';

import 'package:verbarium/data/deck.dart';
import 'package:verbarium/data/store.dart';

/// every core word, read straight from the deck files (a rank may be spread over several: 1-squire.txt, 1-squire-b.txt)
List<Word> coreWords({DeckText? extras}) {
  final files =
      Directory('assets/deck')
          .listSync()
          .whereType<File>()
          .where((f) => RegExp(r'/[1-6]-[^/]*\.txt$').hasMatch(f.path))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  return [
    for (final f in files)
      ...Deck.parse(f.readAsStringSync(), extras: extras, tier: int.parse(f.uri.pathSegments.last[0])),
  ];
}

class FailingBackend extends MemoryBackend {
  bool blocked = true;
  FailingBackend(super.text);

  @override
  void save(String text) {
    if (blocked) throw const FileSystemException('out of space');
    super.save(text);
  }
}
