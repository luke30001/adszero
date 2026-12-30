import '../../core/ProduzioneInvio/Creation/CreationDraft.dart';
import '../../ports/persistence/CreationDraftRepository.dart';
import 'Memory.dart';
import 'mappers/CreationDraftJsonMapper.dart';

/// Adapter su file cifrato della porta [CreationDraftRepository].
///
/// Salva le bozze in `assets/Drafts/drafts.json` tramite [Memory].
class FileCreationDraftRepositoryAdapter implements CreationDraftRepository {
  FileCreationDraftRepositoryAdapter({Memory? memory})
    : memory = memory ?? const Memory('Drafts');

  final Memory memory;

  static const String _draftsFile = 'drafts.json';

  @override
  Future<List<CreationDraft>> listAll() async {
    final Object? decoded = await memory.readJsonEnc(
      _draftsFile,
      fallback: <Object?>[],
    );
    if (decoded == null) {
      return const <CreationDraft>[];
    }
    if (decoded is! List) {
      throw const FormatException('Archivio bozze non valido.');
    }
    final List<CreationDraft> drafts = <CreationDraft>[];
    for (final Object? item in decoded) {
      if (item is! Map) {
        throw const FormatException('Bozza non valida.');
      }
      drafts.add(
        CreationDraftJsonMapper.fromJson(Map<String, dynamic>.from(item)),
      );
    }
    drafts.sort((CreationDraft a, CreationDraft b) {
      return b.createdAt.compareTo(a.createdAt);
    });
    return drafts;
  }

  @override
  Future<void> save(CreationDraft draft) async {
    final List<CreationDraft> drafts = await _readRaw();
    final int index = drafts.indexWhere(
      (CreationDraft item) => item.id == draft.id,
    );
    if (index >= 0) {
      drafts[index] = draft;
    } else {
      drafts.add(draft);
    }
    await _write(drafts);
  }

  @override
  Future<void> delete(String id) async {
    final List<CreationDraft> drafts = await _readRaw();
    drafts.removeWhere((CreationDraft item) => item.id == id);
    await _write(drafts);
  }

  Future<List<CreationDraft>> _readRaw() async {
    try {
      return List<CreationDraft>.of(await listAll());
    } on FormatException {
      return <CreationDraft>[];
    }
  }

  Future<void> _write(List<CreationDraft> drafts) {
    return memory.writeJsonEnc(_draftsFile, <Map<String, dynamic>>[
      for (final CreationDraft draft in drafts)
        CreationDraftJsonMapper.toJson(draft),
    ]);
  }
}
