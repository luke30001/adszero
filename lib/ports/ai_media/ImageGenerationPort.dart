/// Porta per generare immagini tramite un modello AI.
abstract interface class ImageGenerationPort {
  /// Genera un'immagine dal [prompt] e restituisce i byte PNG/JPG.
  Future<List<int>> generateImage(String prompt, {String? size});
}
