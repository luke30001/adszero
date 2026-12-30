import '../../../core/ProduzioneInvio/Creation/CreationDraft.dart';
import '../../../core/ProduzioneInvio/Creation/CreativeFormat.dart';
import '../../../core/shared_domain/ImageData.dart';

/// Mappa le bozze create dal chatbot tra dominio e JSON.
class CreationDraftJsonMapper {
  const CreationDraftJsonMapper._();

  static CreationDraft fromJson(Map<String, dynamic> source) {
    final Object? id = source['id'];
    final Object? brandName = source['brandName'];
    final Object? prompt = source['prompt'];
    final Object? caption = source['caption'];
    final Object? createdAtRaw = source['createdAt'];
    if (id is! String ||
        brandName is! String ||
        prompt is! String ||
        caption is! String ||
        createdAtRaw is! String) {
      throw const FormatException('Bozza JSON non valida.');
    }
    ImageData? image;
    final Object? imageBase64 = source['imageBase64'];
    if (imageBase64 is String && imageBase64.trim().isNotEmpty) {
      image = ImageData.fromBase64(imageBase64);
    }
    final DateTime? createdAt = DateTime.tryParse(createdAtRaw);
    if (createdAt == null) {
      throw const FormatException('Data bozza non valida.');
    }
    return CreationDraft(
      id: id,
      brandName: brandName,
      prompt: prompt,
      format: CreativeFormat.tryParse(source['format']),
      caption: caption,
      tags: _strings(source['tags']),
      image: image,
      scenes: _strings(source['scenes']),
      platforms: _strings(source['platforms']),
      published: source['published'] == true,
      createdAt: createdAt,
    );
  }

  static Map<String, dynamic> toJson(CreationDraft draft) {
    return <String, dynamic>{
      'id': draft.id,
      'brandName': draft.brandName,
      'prompt': draft.prompt,
      'format': draft.format.wireName,
      'caption': draft.caption,
      'tags': draft.tags,
      'imageBase64': draft.image?.base64,
      'scenes': draft.scenes,
      'platforms': draft.platforms,
      'published': draft.published,
      'createdAt': draft.createdAt.toIso8601String(),
    };
  }

  static List<String> _strings(Object? raw) {
    if (raw is! List) {
      return const <String>[];
    }
    return List<String>.unmodifiable(<String>[
      for (final Object? item in raw)
        if (item != null && item.toString().trim().isNotEmpty)
          item.toString().trim(),
    ]);
  }
}
