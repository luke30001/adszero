import 'dart:convert';

import '../../../ports/ai_media/ImageGenerationPort.dart';
import '../../../ports/ai_media/LLMPort.dart';
import '../../Fondazione/BrandProfile/Brand.dart';
import '../../Fondazione/SocialCollection/Post.dart';
import '../../shared_domain/ImageData.dart';
import '../../shared_domain/LLMMessage.dart';
import '../../shared_domain/LLMRequest.dart';
import '../../shared_domain/StructuredLLMResult.dart';
import 'ReputationFixResult.dart';
import 'ReputationRisk.dart';
import 'ReputationRiskAnalyzer.dart';

/// Rigenera un post applicando i consigli di fix dei rischi selezionati.
///
/// Usa DeepSeek per caption e testi e, se richiesto, GPT Image tramite
/// [imageGenerator] per la nuova immagine.
class ReputationRiskFixer {
  ReputationRiskFixer({
    required this.llm,
    this.imageGenerator,
    this.model = ReputationRiskAnalyzer.defaultModel,
    this.timeout = const Duration(seconds: 120),
  });

  static const String defaultModel = ReputationRiskAnalyzer.defaultModel;

  final LLMPort llm;
  final ImageGenerationPort? imageGenerator;
  final String model;
  final Duration timeout;

  Future<ReputationFixResult> fix({
    required Brand brand,
    required Post post,
    required List<ReputationRisk> risks,
  }) async {
    if (risks.isEmpty) {
      return ReputationFixResult(caption: post.caption);
    }
    final LLMRequest request = LLMRequest(
      messages: <LLMMessage>[
        const LLMMessage.system(ReputationRiskAnalyzer.fixSystemPrompt),
        LLMMessage.user(_userPrompt(brand, post, risks)),
      ],
      model: model,
      temperature: 0.3,
      responseFormat: LLMResponseFormat.jsonSchema(
        name: ReputationRiskAnalyzer.fixSchemaName,
        schema: ReputationRiskAnalyzer.fixResponseSchema,
        strict: true,
      ),
      timeout: timeout,
    );
    final StructuredLLMResult result = await llm.complete(request);
    final Map<String, dynamic> data = result.json;
    final String caption = _text(data['caption']).isEmpty
        ? post.caption
        : _text(data['caption']);
    final String imagePrompt = _text(data['imagePrompt']);
    final bool needsNewImage = data['needsNewImage'] == true;
    final List<String> resolutions = <String>[];
    final Object? resolutionsRaw = data['riskResolutions'];
    if (resolutionsRaw is List) {
      for (final Object? item in resolutionsRaw) {
        if (item is Map) {
          final String resolution = _text(item['resolution']);
          final String riskId = _text(item['riskId']);
          if (resolution.isNotEmpty) {
            resolutions.add(
              riskId.isEmpty ? resolution : '$riskId: $resolution',
            );
          }
        }
      }
    }
    ImageData? image;
    if (needsNewImage && imagePrompt.isNotEmpty) {
      final ImageGenerationPort? generator = imageGenerator;
      if (generator != null) {
        final List<int> bytes = await generator.generateImage(imagePrompt);
        image = ImageData.fromBytes(bytes);
      }
    }
    return ReputationFixResult(
      caption: caption,
      image: image,
      imagePrompt: imagePrompt,
      needsNewImage: needsNewImage,
      resolutions: List<String>.unmodifiable(resolutions),
    );
  }

  static String _userPrompt(
    Brand brand,
    Post post,
    List<ReputationRisk> risks,
  ) {
    final List<Map<String, dynamic>> riskPayload = <Map<String, dynamic>>[
      for (final ReputationRisk risk in risks)
        <String, dynamic>{
          'riskId': risk.id,
          'problem': risk.problem,
          'severity': risk.severity.wireName,
          'motivation': risk.motivation,
          'impact': risk.impact,
          'element': risk.element.wireName,
          'fixSuggestions': risk.fixSuggestions,
        },
    ];
    return 'Brand: ${brand.name}\n${brand.description}\n\n'
        'Post originale:\n${jsonEncode(<String, dynamic>{
          'platform': post.social.platform?.label ?? post.social.name,
          'caption': post.caption,
          'imageUrl': post.imageUrl,
        })}\n\n'
        'Rischi selezionati:\n${jsonEncode(riskPayload)}\n\n'
        'Restituisci il post corretto in JSON conforme allo schema.';
  }

  static String _text(Object? value) =>
      value == null ? '' : value.toString().trim();
}
