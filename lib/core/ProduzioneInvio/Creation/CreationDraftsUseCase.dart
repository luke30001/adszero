import '../../../ports/inbound/CreationDraftsInputPort.dart';
import '../../../ports/persistence/CreationDraftRepository.dart';
import 'CreationDraft.dart';

/// Caso d'uso di elenco, salvataggio ed eliminazione delle bozze.
class CreationDraftsUseCase implements CreationDraftsInputPort {
  const CreationDraftsUseCase({required this.repository});

  final CreationDraftRepository repository;

  @override
  Future<List<CreationDraft>> list() => repository.listAll();

  @override
  Future<void> save(CreationDraft draft) => repository.save(draft);

  @override
  Future<void> delete(String id) => repository.delete(id);
}
