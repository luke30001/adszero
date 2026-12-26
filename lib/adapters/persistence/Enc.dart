import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/api.dart';
import 'package:pointycastle/block/aes.dart';
import 'package:pointycastle/block/modes/gcm.dart';

/// Cifratura e decifratura simmetrica AES-256-GCM.
///
/// Il formato del testo cifrato è `nonce || ciphertext || tag`:
/// - 12 byte di nonce casuale;
/// - testo cifrato della stessa lunghezza del testo in chiaro;
/// - 16 byte di tag di autenticazione GCM.
///
/// Ogni chiamata a [encrypt] genera un nuovo nonce casuale. Lo stesso nonce
/// non deve mai essere riutilizzato con la stessa chiave.
class Enc {
  /// Crea un cifratore AES-256 con una chiave di [keyLength] byte.
  Enc(List<int> key) : _key = _validateKey(key);

  /// Crea un cifratore AES-256 da una chiave codificata in Base64.
  factory Enc.fromBase64(String key) => Enc(base64Decode(key));

  /// Crea un cifratore AES-256 con una chiave casuale.
  factory Enc.generate() => Enc(generateKey());

  /// Lunghezza in byte di una chiave AES-256.
  static const int keyLength = 32;

  /// Lunghezza in byte del nonce GCM.
  static const int nonceLength = 12;

  /// Lunghezza in byte del tag di autenticazione GCM.
  static const int tagLength = 16;

  static final Random _random = Random.secure();

  final Uint8List _key;

  /// Copia della chiave AES-256 usata da questo cifratore.
  Uint8List get key => Uint8List.fromList(_key);

  /// Genera una chiave AES-256 casuale di [keyLength] byte.
  static Uint8List generateKey() {
    return Uint8List.fromList(
      List<int>.generate(keyLength, (_) => _random.nextInt(256)),
    );
  }

  /// Cifra [plaintext] con AES-256-GCM e restituisce `nonce || ciphertext || tag`.
  Uint8List encrypt(List<int> plaintext) {
    final Uint8List nonce = _randomNonce();
    final GCMBlockCipher cipher = _createCipher(true, nonce);
    final Uint8List encrypted = cipher.process(Uint8List.fromList(plaintext));

    final Uint8List output = Uint8List(nonceLength + encrypted.length);
    output.setRange(0, nonceLength, nonce);
    output.setRange(nonceLength, output.length, encrypted);
    return output;
  }

  /// Decifra [ciphertext] nel formato `nonce || ciphertext || tag`.
  ///
  /// Lancia [FormatException] se il dato è troppo corto, malformato oppure se
  /// il tag di autenticazione non è valido (dato alterato o chiave errata).
  Uint8List decrypt(List<int> ciphertext) {
    final Uint8List input = Uint8List.fromList(ciphertext);
    if (input.length < nonceLength + tagLength) {
      throw const FormatException('Testo cifrato troppo corto.');
    }

    final Uint8List nonce = Uint8List.sublistView(input, 0, nonceLength);
    final Uint8List payload = Uint8List.sublistView(input, nonceLength);
    final GCMBlockCipher cipher = _createCipher(false, nonce);
    try {
      return cipher.process(payload);
    } on InvalidCipherTextException catch (error) {
      throw FormatException('Testo cifrato non valido: ${error.message}');
    }
  }

  /// Cifra [plaintext] e restituisce il risultato in Base64.
  String encryptString(String plaintext) {
    return base64Encode(encrypt(utf8.encode(plaintext)));
  }

  /// Decifra un testo prodotto da [encryptString].
  String decryptString(String ciphertext) {
    final List<int> bytes;
    try {
      bytes = base64Decode(ciphertext);
    } on FormatException {
      throw const FormatException('Testo cifrato Base64 non valido.');
    }
    return utf8.decode(decrypt(bytes));
  }

  GCMBlockCipher _createCipher(bool forEncryption, Uint8List nonce) {
    return GCMBlockCipher(AESEngine())..init(
      forEncryption,
      AEADParameters(KeyParameter(_key), tagLength * 8, nonce, Uint8List(0)),
    );
  }

  static Uint8List _randomNonce() {
    return Uint8List.fromList(
      List<int>.generate(nonceLength, (_) => _random.nextInt(256)),
    );
  }

  static Uint8List _validateKey(List<int> key) {
    if (key.length != keyLength) {
      throw ArgumentError.value(
        key.length,
        'key',
        'La chiave AES-256 deve essere di $keyLength byte.',
      );
    }
    for (final int byte in key) {
      if (byte < 0 || byte > 255) {
        throw ArgumentError.value(
          byte,
          'key',
          'La chiave deve contenere solo byte (0-255).',
        );
      }
    }
    return Uint8List.fromList(key);
  }
}
