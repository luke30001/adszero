import 'dart:convert';
import 'dart:typed_data';

import 'Sha256.dart';

/// Immagine identificata dall'hash SHA-256 del proprio contenuto.
class ImageData {
  const ImageData._({required this.hash, required this.bytes});

  /// Crea un'immagine a partire dai [bytes], calcolandone l'hash SHA-256.
  factory ImageData.fromBytes(List<int> bytes) {
    if (bytes.isEmpty) {
      throw const FormatException('Immagine vuota.');
    }
    return ImageData._(
      hash: hashOf(bytes),
      bytes: Uint8List.fromList(bytes),
    );
  }

  /// Crea un'immagine in memoria identificata da [hash].
  factory ImageData.fromHash(String hash, List<int> bytes) {
    final String normalized = normalizeHash(hash);
    if (bytes.isEmpty) {
      throw const FormatException('Immagine vuota.');
    }
    return ImageData._(
      hash: normalized,
      bytes: Uint8List.fromList(bytes),
    );
  }

  /// Crea un riferimento a un'immagine non ancora caricata in memoria.
  factory ImageData.reference(String hash) {
    return ImageData._(hash: normalizeHash(hash), bytes: Uint8List(0));
  }

  /// Ricostruisce un'immagine da una stringa base64 (formato legacy).
  factory ImageData.fromBase64(String value) {
    final String normalized = _stripDataUriPrefix(value.trim());
    final List<int> bytes;
    try {
      bytes = base64Decode(normalized);
    } on FormatException {
      throw const FormatException('Immagine base64 non valida.');
    }
    return ImageData.fromBytes(bytes);
  }

  /// Hash SHA-256 esadecimale del contenuto dell'immagine.
  final String hash;

  /// Byte dell'immagine caricati in memoria; vuoto se non ancora letta.
  final Uint8List bytes;

  /// `true` se i byte dell'immagine sono presenti in memoria.
  bool get isLoaded => bytes.isNotEmpty;

  /// Codifica Base64 dell'immagine, usata come formato di interscambio.
  String get base64 => base64Encode(bytes);

  /// Calcola l'hash SHA-256 esadecimale di [bytes].
  static String hashOf(List<int> bytes) => sha256Hex(bytes);

  /// Valida e normalizza un hash SHA-256 esadecimale.
  static String normalizeHash(String hash) {
    final String normalized = hash.trim().toLowerCase();
    if (!_hashPattern.hasMatch(normalized)) {
      throw const FormatException('Hash immagine non valido.');
    }
    return normalized;
  }

  /// `true` se [value] è un hash SHA-256 esadecimale valido.
  static bool isValidHash(Object? value) {
    return value is String && _hashPattern.hasMatch(value.trim().toLowerCase());
  }

  static final RegExp _hashPattern = RegExp(r'^[0-9a-f]{64}$');

  static String _stripDataUriPrefix(String value) {
    if (!value.startsWith('data:')) {
      return value;
    }
    final int comma = value.indexOf(',');
    return comma == -1 ? value : value.substring(comma + 1);
  }
}
