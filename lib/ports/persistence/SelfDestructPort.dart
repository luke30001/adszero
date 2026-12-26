/// Porta per distruggere definitivamente tutti i dati dell'applicazione.
abstract interface class SelfDestructPort {
  /// Elimina tutti i dati persistenti dell'applicazione.
  Future<void> destroy();
}
