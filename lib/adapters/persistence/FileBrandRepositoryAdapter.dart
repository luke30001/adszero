import 'dart:isolate';

import '../../core/Fondazione/BrandProfile/Brand.dart';
import '../../core/Fondazione/BrandProfile/Logo.dart';
import '../../core/Fondazione/BrandProfile/StoredBrand.dart';
import '../../core/Fondazione/SocialAccount/Social.dart';
import '../../core/Fondazione/SocialCollection/Post.dart';
import '../../core/shared_domain/ImageData.dart';
import '../../core/shared_domain/ImageStore.dart';
import '../../ports/persistence/BrandRepository.dart';
import 'Memory.dart';
import 'mappers/BrandJsonMapper.dart';

/// Adapter su file della porta [BrandRepository].
///
/// Salva i brand nella cartella `assets/Brand` e ne registra gli hash
/// nell'indice `assets/Index`. Le immagini di logo e post sono salvate nella
/// cartella `assets/Image` tramite [ImageStore] e referenziate per hash.
class FileBrandRepositoryAdapter implements BrandRepository {
  FileBrandRepositoryAdapter({
    Memory? index,
    Memory? brands,
    required this.images,
  }) : index = index ?? const Memory('Index'),
       brands = brands ?? const Memory('Brand');

  /// Memoria dell'indice degli hash dei brand salvati.
  final Memory index;

  /// Memoria dei file dei brand.
  final Memory brands;

  /// Modulo core per salvare e rileggere le immagini per hash.
  final ImageStore images;

  static const String _indexFile = 'index.json';

  static String _brandFile(String hash) => '$hash.json';

  @override
  Future<bool> save(Brand brand, {String? hash}) async {
    final bool isNew = hash == null || hash.isEmpty;
    final String effectiveHash = isNew ? brand.sha256() : hash;
    await _saveBrandImages(brand);
    await brands.writeTextEnc(
      _brandFile(effectiveHash),
      BrandJsonMapper.toWritable(brand),
    );
    if (isNew) {
      final List<String> hashes = await _readHashes();
      if (!hashes.contains(effectiveHash)) {
        hashes.add(effectiveHash);
      }
      await index.writeJsonEnc(_indexFile, hashes);
    }
    return isNew;
  }

  @override
  Future<List<StoredBrand>> listAll() {
    // Lettura e decifratura possono essere pesanti con molti brand o file
    // legacy: eseguirle in un isolate dedicato evita di bloccare la UI.
    return Isolate.run(_loadAllBrands);
  }

  Future<List<StoredBrand>> _loadAllBrands() async {
    final List<String> hashes = await _readHashes();
    final List<StoredBrand> entries = <StoredBrand>[];
    for (final String hash in hashes) {
      final Brand? brand = await _readBrand(hash);
      if (brand != null) {
        entries.add((hash: hash, brand: brand));
      }
    }
    return entries;
  }

  @override
  Future<void> delete(String hash) async {
    if (hash.isNotEmpty) {
      await brands.delete(_brandFile(hash));
    }
    final List<String> hashes = await _readHashes();
    hashes.removeWhere((String item) => item == hash);
    await index.writeJsonEnc(_indexFile, hashes);
  }

  Future<Brand?> _readBrand(String hash) async {
    if (hash.isEmpty) {
      return null;
    }
    final String? source = await brands.readTextEnc(_brandFile(hash));
    if (source == null) {
      return null;
    }
    final Brand hydrated = await _hydrateBrand(
      BrandJsonMapper.fromWritable(source),
    );
    // I brand salvati con il vecchio formato incorporano le immagini in
    // base64 e possono pesare decine di MB. Dopo aver salvato le immagini per
    // hash riscriviamo il brand nel formato attuale, cosi' le aperture
    // successive restano rapide.
    final String writable = BrandJsonMapper.toWritable(hydrated);
    if (writable != source) {
      await brands.writeTextEnc(_brandFile(hash), writable);
    }
    return hydrated;
  }

  /// Salva le immagini in memoria del brand se l'hash non è ancora su disco.
  Future<void> _saveBrandImages(Brand brand) async {
    final Logo? logo = brand.logo;
    if (logo != null) {
      await images.save(logo.image);
    }
    for (final Social social in brand.social) {
      for (final Post post in social.posts) {
        await images.save(post.image);
      }
    }
  }

  /// Carica in memoria le immagini referenziate per hash e salva quelle legacy.
  Future<Brand> _hydrateBrand(Brand brand) async {
    final Logo? logo = brand.logo;
    final Logo? hydratedLogo = logo == null
        ? null
        : Logo.fromImage(
            await _resolveImage(logo.image),
            fileName: logo.fileName,
          );
    final List<Social> socials = <Social>[];
    for (final Social social in brand.social) {
      final List<Post> posts = <Post>[];
      for (final Post post in social.posts) {
        posts.add(post.withImage(await _resolveImage(post.image)));
      }
      socials.add(Social(social.name, social.credentials, posts));
    }
    return Brand(brand.name, brand.description, hydratedLogo, socials);
  }

  Future<ImageData> _resolveImage(ImageData image) async {
    if (image.isLoaded) {
      await images.save(image);
      return image;
    }
    final ImageData? loaded = await images.read(image.hash);
    if (loaded == null) {
      throw StateError(
        'Immagine ${image.hash} non trovata nell\'archivio.',
      );
    }
    return loaded;
  }

  Future<List<String>> _readHashes() async {
    final Object? decoded = await index.readJsonEnc(
      _indexFile,
      fallback: <String>[],
    );
    if (decoded is! List) {
      throw const FormatException('Indice dei brand non valido.');
    }
    return decoded.whereType<String>().toList();
  }
}
