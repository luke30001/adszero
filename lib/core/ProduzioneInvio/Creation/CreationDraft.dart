import '../../shared_domain/ImageData.dart';
import 'CreativeFormat.dart';

/// Bozza creata dal chatbot, riapribile e pubblicabile in seguito.
class CreationDraft {
  const CreationDraft({
    required this.id,
    required this.brandName,
    required this.prompt,
    required this.format,
    required this.caption,
    required this.tags,
    required this.createdAt,
    this.image,
    this.scenes = const <String>[],
    this.platforms = const <String>[],
    this.published = false,
  });

  final String id;
  final String brandName;
  final String prompt;
  final CreativeFormat format;
  final String caption;
  final List<String> tags;
  final ImageData? image;
  final List<String> scenes;
  final List<String> platforms;
  final bool published;
  final DateTime createdAt;

  String get fullCaption {
    if (tags.isEmpty) {
      return caption;
    }
    final String hashtags = tags
        .map((String tag) => '#${tag.replaceAll(RegExp(r'^#+'), '')}')
        .join(' ');
    return caption.trim().isEmpty
        ? hashtags
        : '${caption.trim()}\n\n$hashtags';
  }

  CreationDraft copyWith({
    String? caption,
    List<String>? tags,
    List<String>? platforms,
    bool? published,
    ImageData? image,
  }) {
    return CreationDraft(
      id: id,
      brandName: brandName,
      prompt: prompt,
      format: format,
      caption: caption ?? this.caption,
      tags: tags ?? this.tags,
      image: image ?? this.image,
      scenes: scenes,
      platforms: platforms ?? this.platforms,
      published: published ?? this.published,
      createdAt: createdAt,
    );
  }
}
