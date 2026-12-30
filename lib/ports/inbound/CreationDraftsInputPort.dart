import '../../core/ProduzioneInvio/Creation/CreationDraft.dart';

/// Contratto del caso d'uso di gestione delle bozze create dal chatbot.
abstract interface class CreationDraftsInputPort {
  Future<List<CreationDraft>> list();

  Future<void> save(CreationDraft draft);

  Future<void> delete(String id);
}
