import 'dart:io';

import '../../ports/persistence/SelfDestructPort.dart';
import 'Memory.dart';

/// Adapter su filesystem della porta [SelfDestructPort].
///
/// Elimina ricorsivamente la cartella radice dei dati persistenti
/// (`assets`), rimuovendo brand, indice e immagini salvate.
class FileSelfDestructAdapter implements SelfDestructPort {
  const FileSelfDestructAdapter({this.root = Memory.assetFolder});

  /// Cartella radice dei dati persistenti eliminata da [destroy].
  final String root;

  @override
  Future<void> destroy() async {
    final Directory directory = Directory(root);
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  }
}
