import '../../core/ProduzioneInvio/Creation/CreationDraft.dart';

/// Porta di persistenza delle bozze create dal chatbot.
abstract interface class CreationDraftRepository {
  Future<List<CreationDraft>> listAll();

  Future<void> save(CreationDraft draft);

  Future<void> delete(String id);
}
