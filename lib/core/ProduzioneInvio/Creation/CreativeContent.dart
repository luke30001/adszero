/// Contenuto generato per una bozza social.
class CreativeContent {
  const CreativeContent({
    required this.caption,
    required this.tags,
    required this.imagePrompt,
    this.scenes = const <String>[],
  });

  final String caption;
  final List<String> tags;
  final String imagePrompt;

  /// Scene dello storyboard per il formato video.
  final List<String> scenes;
}
