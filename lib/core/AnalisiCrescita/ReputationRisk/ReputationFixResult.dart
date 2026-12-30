import '../../shared_domain/ImageData.dart';

/// Esito della correzione Automatica di un post con rischi selezionati.
class ReputationFixResult {
  const ReputationFixResult({
    required this.caption,
    this.image,
    this.imagePrompt = '',
    this.needsNewImage = false,
    this.resolutions = const <String>[],
  });

  /// Nuova caption del post corretto.
  final String caption;

  /// Nuova immagine, se rigenerata.
  final ImageData? image;

  /// Prompt usato per rigenerare l'immagine.
  final String imagePrompt;

  /// Indica se il modello ha richiesto una nuova immagine.
  final bool needsNewImage;

  /// Descrizione testuale di come ogni rischio è stato risolto.
  final List<String> resolutions;
}
