import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:adszero/adapters/persistence/FileBrandRepositoryAdapter.dart';
import 'package:adszero/adapters/persistence/FileReadImageAdapter.dart';
import 'package:adszero/adapters/persistence/FileSaveImageAdapter.dart';
import 'package:adszero/adapters/persistence/Memory.dart';
import 'package:adszero/adapters/persistence/mappers/PostJsonMapper.dart';
import 'package:adszero/adapters/persistence/mappers/SocialJsonMapper.dart';
import 'package:adszero/core/Fondazione/BrandProfile/Brand.dart';
import 'package:adszero/core/Fondazione/BrandProfile/Logo.dart';
import 'package:adszero/core/Fondazione/BrandProfile/StoredBrand.dart';
import 'package:adszero/core/Fondazione/SocialAccount/Social.dart';
import 'package:adszero/core/Fondazione/SocialCollection/Post.dart';
import 'package:adszero/core/shared_domain/ImageData.dart';
import 'package:adszero/core/shared_domain/Sha256.dart';
import 'package:adszero/core/shared_domain/ImageStore.dart';
import 'package:adszero/ports/storage/ReadImagePort.dart';
import 'package:adszero/ports/storage/SaveImagePort.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSaveImage implements SaveImagePort {
  final Map<String, List<int>> stored = <String, List<int>>{};

  @override
  Future<void> save(String hash, List<int> bytes) async {
    stored[hash] = List<int>.of(bytes);
  }
}

class _FakeReadImage implements ReadImagePort {
  _FakeReadImage(this.byHash);

  final Map<String, Uint8List> byHash;

  @override
  Future<Uint8List?> read(String hash) async => byHash[hash];
}

Post _post(String caption, List<int> bytes) {
  return Post.fromBytes(
    social: Social('instagram', <String, dynamic>{
      'accessToken': 'token',
      'instagramBusinessAccountId': '17841400000000000',
    }),
    caption: caption,
    imageBytes: bytes,
  );
}

void main() {
  group('ImageData', () {
    test('sha256Hex calcola il vettore noto SHA-256', () {
      expect(
        sha256Hex(utf8.encode('abc')),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
    });

    test('calcola hash SHA-256 e converta da/verso base64', () {
      final List<int> bytes = utf8.encode('immagine-di-test');
      final ImageData image = ImageData.fromBytes(bytes);

      expect(image.hash, ImageData.hashOf(bytes));
      expect(image.hash.length, 64);
      expect(image.isLoaded, isTrue);
      expect(image.base64, base64Encode(bytes));

      final ImageData decoded = ImageData.fromBase64(image.base64);
      expect(decoded.hash, image.hash);
      expect(decoded.bytes, orderedEquals(bytes));
    });

    test('rifiuta byte vuoti e hash non validi', () {
      expect(() => ImageData.fromBytes(<int>[]), throwsFormatException);
      expect(() => ImageData.reference('non-valido'), throwsFormatException);
      expect(() => ImageData.fromBase64(''), throwsFormatException);
    });

    test('reference mantiene hash senza byte in memoria', () {
      final String hash = ImageData.hashOf(<int>[1, 2, 3]);
      final ImageData reference = ImageData.reference(hash);

      expect(reference.hash, hash);
      expect(reference.isLoaded, isFalse);
      expect(reference.bytes, isEmpty);
    });
  });

  group('ImageStore', () {
    test(
      'init salva l\'immagine tramite SaveImage e restituisce i byte',
      () async {
        final _FakeSaveImage save = _FakeSaveImage();
        final ImageStore store = ImageStore(
          saveImage: save,
          readImage: _FakeReadImage(<String, Uint8List>{}),
        );
        final List<int> bytes = <int>[9, 8, 7, 6];

        final ImageData image = await store.init(bytes);

        expect(image.hash, ImageData.hashOf(bytes));
        expect(image.bytes, orderedEquals(bytes));
        expect(save.stored[image.hash], orderedEquals(bytes));
      },
    );

    test('read carica in memoria i byte tramite ReadImage', () async {
      final List<int> bytes = <int>[4, 5, 6];
      final String hash = ImageData.hashOf(bytes);
      final ImageStore store = ImageStore(
        saveImage: _FakeSaveImage(),
        readImage: _FakeReadImage(<String, Uint8List>{
          hash: Uint8List.fromList(bytes),
        }),
      );

      final ImageData? image = await store.read(hash);

      expect(image, isNotNull);
      expect(image!.hash, hash);
      expect(image.bytes, orderedEquals(bytes));
      expect(await store.read(ImageData.hashOf(<int>[1])), isNull);
      await expectLater(store.read('hash-non-valido'), throwsFormatException);
    });
  });

  group('FileSaveImageAdapter e FileReadImageAdapter', () {
    test('salvano nella cartella Image solo se l\'hash manca', () async {
      final String suffix = DateTime.now().microsecondsSinceEpoch.toString();
      final String subfolder = 'ImageTest_$suffix';
      final Memory memory = Memory(subfolder);
      final FileSaveImageAdapter save = FileSaveImageAdapter(memory: memory);
      final FileReadImageAdapter read = FileReadImageAdapter(memory: memory);
      final List<int> bytes = utf8.encode('contenuto-immagine');
      final String hash = ImageData.hashOf(bytes);

      try {
        expect(await read.read(hash), isNull);

        await save.save(hash, bytes);

        final Uint8List? loaded = await read.read(hash);
        expect(loaded, isNotNull);
        expect(loaded, orderedEquals(bytes));

        // Un secondo salvataggio con lo stesso hash non riscrive il file.
        final List<int> other = utf8.encode('contenuto-diverso');
        await save.save(hash, other);
        expect(await read.read(hash), orderedEquals(bytes));

        await expectLater(
          save.save('hash-non-valido', bytes),
          throwsFormatException,
        );
        await expectLater(
          read.read('hash-non-valido'),
          throwsFormatException,
        );
      } finally {
        final Directory directory = Directory(memory.getAssetSubFolder());
        if (await directory.exists()) {
          await directory.delete(recursive: true);
        }
      }
    });
  });

  group('Post e Brand con hash immagine', () {
    test('Post serializza imageHash e supporta il legacy imageBase64', () {
      final List<int> bytes = <int>[1, 2, 3, 4];
      final Post post = _post('ciao', bytes);
      final Map<String, dynamic> json = PostJsonMapper.toJson(post);

      expect(json['imageHash'], post.imageHash);
      expect(json['imageBase64'], isNull);

      final Post decoded = PostJsonMapper.fromJson(
        Map<String, dynamic>.from(json),
      );
      expect(decoded.imageHash, post.imageHash);
      expect(decoded.imageBytes, isEmpty);

      final Map<String, dynamic> legacy = Map<String, dynamic>.from(json)
        ..remove('imageHash')
        ..['imageBase64'] = base64Encode(bytes);
      final Post decodedLegacy = PostJsonMapper.fromJson(legacy);
      expect(decodedLegacy.imageHash, post.imageHash);
      expect(decodedLegacy.imageBytes, orderedEquals(bytes));
    });

    test(
      'FileBrandRepositoryAdapter salva immagini per hash e le ricarica in memoria',
      () async {
        final String suffix = DateTime.now().microsecondsSinceEpoch.toString();
        final Memory indexMemory = Memory('TestIndex_$suffix');
        final Memory brandsMemory = Memory('TestBrand_$suffix');
        final Memory imagesMemory = Memory('TestImages_$suffix');
        final FileSaveImageAdapter saveImage = FileSaveImageAdapter(memory: imagesMemory);
        final FileReadImageAdapter readImage = FileReadImageAdapter(memory: imagesMemory);
        final FileBrandRepositoryAdapter store = FileBrandRepositoryAdapter(
          index: indexMemory,
          brands: brandsMemory,
          images: ImageStore(saveImage: saveImage, readImage: readImage),
        );
        final List<int> logoBytes = utf8.encode('logo-bytes');
        final List<int> postBytes = utf8.encode('post-bytes');
        final Brand brand = Brand(
          'Brand test',
          'Descrizione',
          Logo(logoBytes, fileName: 'logo.png'),
          <Social>[
            Social(
              'instagram',
              <String, dynamic>{
                'accessToken': 'token',
                'instagramBusinessAccountId': '17841400000000000',
              },
              <Post>[_post('post di test', postBytes)],
            ),
          ],
        );

        try {
          await store.save(brand);

          final String logoHash = ImageData.hashOf(logoBytes);
          final String postHash = ImageData.hashOf(postBytes);
          expect(await imagesMemory.exists(logoHash), isTrue);
          expect(await imagesMemory.exists(postHash), isTrue);
          expect(await imagesMemory.read(logoHash), orderedEquals(logoBytes));
          expect(await imagesMemory.read(postHash), orderedEquals(postBytes));

          final List<StoredBrand> loaded = await store.listAll();
          expect(loaded, hasLength(1));
          final Brand reloaded = loaded.single.brand;
          expect(reloaded.logo, isNotNull);
          expect(reloaded.logo!.hash, logoHash);
          expect(reloaded.logo!.src, orderedEquals(logoBytes));
          expect(reloaded.social, hasLength(1));
          expect(reloaded.social.single.posts, hasLength(1));
          final Post reloadedPost = reloaded.social.single.posts.single;
          expect(reloadedPost.imageHash, postHash);
          expect(reloadedPost.imageBytes, orderedEquals(postBytes));

          final String? brandText = await brandsMemory.readTextEnc(
            '${loaded.single.hash}.json',
          );
          expect(brandText, isNotNull);
          final Map<String, dynamic> brandJson =
              jsonDecode(brandText!) as Map<String, dynamic>;
          expect(brandJson['LogoHash'], logoHash);
          expect(brandJson['LogoB64'], isNull);
          final List<dynamic> socialJson = brandJson['Social'] as List<dynamic>;
          final Map<String, dynamic> socialMap =
              jsonDecode(socialJson.single as String) as Map<String, dynamic>;
          final Map<String, dynamic> postJson = jsonDecode(
            (socialMap['posts'] as List<dynamic>).single as String,
          ) as Map<String, dynamic>;
          expect(postJson['imageHash'], postHash);
          expect(postJson['imageBase64'], isNull);
        } finally {
          for (final Memory memory in <Memory>[
            indexMemory,
            brandsMemory,
            imagesMemory,
          ]) {
            final Directory directory = Directory(memory.getAssetSubFolder());
            if (await directory.exists()) {
              await directory.delete(recursive: true);
            }
          }
        }
      },
    );

    test('listBrands migra il formato legacy con immagini base64', () async {
      final String suffix = DateTime.now().microsecondsSinceEpoch.toString();
      final Memory indexMemory = Memory('TestLegacyIndex_$suffix');
      final Memory brandsMemory = Memory('TestLegacyBrand_$suffix');
      final Memory imagesMemory = Memory('TestLegacyImages_$suffix');
      final FileBrandRepositoryAdapter store = FileBrandRepositoryAdapter(
        index: indexMemory,
        brands: brandsMemory,
        images: ImageStore(
          saveImage: FileSaveImageAdapter(memory: imagesMemory),
          readImage: FileReadImageAdapter(memory: imagesMemory),
        ),
      );
      final List<int> logoBytes = utf8.encode('logo-legacy');
      final List<int> postBytes = utf8.encode('post-legacy');
      final String logoHash = ImageData.hashOf(logoBytes);
      final String postHash = ImageData.hashOf(postBytes);
      const String hash = 'legacy-hash';
      final Map<String, dynamic> credentials = <String, dynamic>{
        'accessToken': 'token',
        'instagramBusinessAccountId': '17841400000000000',
      };

      try {
        final Map<String, dynamic> postJson = <String, dynamic>{
          'social': SocialJsonMapper.toWritable(
            Social('instagram', credentials),
            includePosts: false,
          ),
          'caption': 'post legacy',
          'imageBase64': base64Encode(postBytes),
          'hide': false,
        };
        final Map<String, dynamic> socialJson = <String, dynamic>{
          'name': 'instagram',
          'credentials': credentials,
          'posts': <String>[jsonEncode(postJson)],
        };
        final Map<String, dynamic> brandJson = <String, dynamic>{
          'name': 'Legacy',
          'Desc': 'Brand legacy',
          'LogoB64': base64Encode(logoBytes),
          'Social': <String>[jsonEncode(socialJson)],
        };
        await brandsMemory.writeTextEnc('$hash.json', jsonEncode(brandJson));
        await indexMemory.writeJsonEnc('index.json', <String>[hash]);
        expect(await imagesMemory.exists(logoHash), isFalse);
        expect(await imagesMemory.exists(postHash), isFalse);

        final List<StoredBrand> loaded = await store.listAll();
        expect(loaded, hasLength(1));
        final Brand reloaded = loaded.single.brand;
        expect(reloaded.logo?.src, orderedEquals(logoBytes));
        expect(
          reloaded.social.single.posts.single.imageBytes,
          orderedEquals(postBytes),
        );
        expect(await imagesMemory.exists(logoHash), isTrue);
        expect(await imagesMemory.exists(postHash), isTrue);

        final String? migrated = await brandsMemory.readTextEnc('$hash.json');
        expect(migrated, isNotNull);
        expect(migrated!.contains('imageBase64'), isFalse);
        expect(migrated.contains('LogoB64'), isFalse);
        final Map<String, dynamic> migratedJson =
            jsonDecode(migrated) as Map<String, dynamic>;
        expect(migratedJson['LogoHash'], logoHash);
        final List<dynamic> socialJsonList =
            migratedJson['Social'] as List<dynamic>;
        final Map<String, dynamic> migratedSocial =
            jsonDecode(socialJsonList.single as String) as Map<String, dynamic>;
        final Map<String, dynamic> migratedPost = jsonDecode(
          (migratedSocial['posts'] as List<dynamic>).single as String,
        ) as Map<String, dynamic>;
        expect(migratedPost['imageHash'], postHash);

        final List<StoredBrand> loadedAgain = await store.listAll();
        expect(loadedAgain, hasLength(1));
        expect(
          loadedAgain.single.brand.social.single.posts.single.imageBytes,
          orderedEquals(postBytes),
        );
      } finally {
        for (final Memory memory in <Memory>[
          indexMemory,
          brandsMemory,
          imagesMemory,
        ]) {
          final Directory directory = Directory(memory.getAssetSubFolder());
          if (await directory.exists()) {
            await directory.delete(recursive: true);
          }
        }
      }
    });
  });
}
