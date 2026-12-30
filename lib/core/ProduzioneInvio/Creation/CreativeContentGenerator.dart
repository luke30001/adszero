import 'dart:convert';

import '../../../ports/ai_media/LLMPort.dart';
import '../../Fondazione/BrandProfile/Brand.dart';
import '../../shared_domain/LLMMessage.dart';
import '../../shared_domain/LLMRequest.dart';
import '../../shared_domain/StructuredLLMResult.dart';
import 'CreativeContent.dart';
import 'CreativeFormat.dart';

/// Genera caption, tag, prompt immagine e storyboard per un brief approvato.
class CreativeContentGenerator {
  CreativeContentGenerator({
    required this.llm,
    this.model = defaultModel,
    this.timeout = const Duration(seconds: 120),
  });

  static const String defaultModel = 'deepseek/deepseek-v4.1-flash-1214';
  static const String schemaName = 'creative_content';

  static const String systemPrompt =
      'Sei un copywriter e social media strategist. Genera una caption efficace, '
      'tag/hashtag pertinenti, un prompt per l\'immagine principale e, se il '
      'formato è video, l\'elenco delle scene dello storyboard. Rispetta il '
      'brand e il brief. Rispondi solo con JSON conforme allo schema richiesto.';

  final LLMPort llm;
  final String model;
  final Duration timeout;

  static Map<String, dynamic> get responseSchema {
    return <String, dynamic>{
      'type': 'object',
      'additionalProperties': false,
      'required': <String>['caption', 'tags', 'imagePrompt', 'scenes'],
      'properties': <String, dynamic>{
        'caption': <String, dynamic>{'type': 'string'},
        'tags': <String, dynamic>{
          'type': 'array',
          'items': <String, dynamic>{'type': 'string'},
        },
        'imagePrompt': <String, dynamic>{'type': 'string'},
        'scenes': <String, dynamic>{
          'type': 'array',
          'items': <String, dynamic>{'type': 'string'},
        },
      },
    };
  }

  Future<CreativeContent> generate(
    Brand brand,
    String brief,
    CreativeFormat format,
  ) async {
    final LLMRequest request = LLMRequest(
      messages: <LLMMessage>[
        const LLMMessage.system(systemPrompt),
        LLMMessage.user(
          'Brand: ${brand.name}\nDescrizione: ${brand.description}\n'
          'Colori: ${brand.colors.join(', ')}\n\n'
          'Formato: ${format.label}\nBrief: $brief\n\n'
          'Restituisci caption, tag (senza #), imagePrompt e scenes '
          '(vuoto se il formato è immagine).',
        ),
      ],
      model: model,
      temperature: 0.7,
      responseFormat: LLMResponseFormat.jsonSchema(
        name: schemaName,
        schema: responseSchema,
        strict: true,
      ),
      timeout: timeout,
    );
    final StructuredLLMResult result = await llm.complete(request);
    final Map<String, dynamic> data = result.json;
    return CreativeContent(
      caption: data['caption']?.toString().trim() ?? '',
      tags: _stringList(data['tags']),
      imagePrompt: data['imagePrompt']?.toString().trim() ?? brief,
      scenes: _stringList(data['scenes']),
    );
  }

  static List<String> _stringList(Object? raw) {
    if (raw is! List) {
      return const <String>[];
    }
    return List<String>.unmodifiable(<String>[
      for (final Object? item in raw)
        if (item != null && item.toString().trim().isNotEmpty)
          item.toString().trim().replaceAll(RegExp(r'^#+'), ''),
    ]);
  }

  static String debugJson(CreativeContent content) {
    return jsonEncode(<String, dynamic>{
      'caption': content.caption,
      'tags': content.tags,
      'imagePrompt': content.imagePrompt,
      'scenes': content.scenes,
    });
  }
}
