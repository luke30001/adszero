import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

import 'Enc.dart';

/// Accesso generico ai file dentro una cartella base (asset folder).
class Memory {
  const Memory(this.subpath);

  /// Cartella asset fissa in cui vengono risolti i file.
  static const String assetFolder = 'assets';

  /// Sottopercorso del file dentro [assetFolder].
  final String subpath;

  /// Salt usato per derivare la chiave AES-256 da [subpath].
  static const String _keySalt = 'Pswd109&';

  /// Cifratore AES-256 derivato da [subpath].
  Enc get enc => Enc(_deriveKey());

  /// Deriva una chiave di 32 byte da [subpath] e [_keySalt].
  Uint8List _deriveKey() {
    final List<int> digest = crypto.sha256
        .convert(utf8.encode('$subpath$_keySalt'))
        .bytes;
    return Uint8List.fromList(digest);
  }

  /// Percorso completo per [subpath] dentro [assetFolder].
  String getAssetSubFolder() {
    final String relative = subpath
        .replaceAll(RegExp(r'[\\/]+'), Platform.pathSeparator)
        .replaceAll(RegExp(r'^[\\/]+'), '');
    return '$assetFolder${Platform.pathSeparator}$relative';
  }

  /// Salva [bytes] nel file identificato da [subpath] e restituisce il file.
  Future<File> write(String filepath, List<int> bytes) async {
    final File file = File(_path(filepath));
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Cifra [bytes] con AES-256 e li salva nel file identificato da [subpath].
  Future<File> writeEnc(String filepath, List<int> bytes) {
    return write(filepath, enc.encrypt(bytes));
  }

  /// Legge i byte grezzi del file identificato da [filepath].
  Future<List<int>> read(String filepath) {
    return File(_path(filepath)).readAsBytes();
  }

  /// Legge e decifra il file identificato da [filepath].
  Future<List<int>> readEnc(String filepath) async {
    return enc.decrypt(await read(filepath));
  }

  /// Indica se il file identificato da [filepath] esiste.
  Future<bool> exists(String filepath) {
    return File(_path(filepath)).exists();
  }

  /// Cifra [text] in UTF-8 e lo salva nel file identificato da [filepath].
  Future<File> writeTextEnc(String filepath, String text) {
    return writeEnc(filepath, utf8.encode(text));
  }

  /// Legge e decifra il file identificato da [filepath] come testo UTF-8.
  ///
  /// Restituisce `null` se il file non esiste.
  Future<String?> readTextEnc(String filepath) async {
    if (!await exists(filepath)) {
      return null;
    }
    return utf8.decode(await readEnc(filepath));
  }

  /// Cifra [value] come JSON e lo salva nel file identificato da [filepath].
  Future<File> writeJsonEnc(String filepath, Object? value) {
    return writeTextEnc(filepath, jsonEncode(value));
  }

  /// Legge e decifra il file identificato da [filepath] come JSON.
  ///
  /// Restituisce [fallback] se il file non esiste.
  Future<Object?> readJsonEnc(String filepath, {Object? fallback}) async {
    final String? text = await readTextEnc(filepath);
    if (text == null) {
      return fallback;
    }
    return jsonDecode(text);
  }

  /// Elimina il file identificato da [filepath] se esiste.
  Future<void> delete(String filepath) async {
    final File file = File(_path(filepath));
    if (await file.exists()) {
      await file.delete();
    }
  }

  String _path(String filepath) {
    return '${getAssetSubFolder()}${Platform.pathSeparator}$filepath';
  }
}
