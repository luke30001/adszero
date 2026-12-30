import 'dart:convert';

import '../../../ports/ai_media/LLMPort.dart';
import '../../Fondazione/BrandProfile/Brand.dart';
import '../../Fondazione/SocialCollection/Post.dart';
import '../../shared_domain/LLMMessage.dart';
import '../../shared_domain/LLMRequest.dart';
import '../../shared_domain/StructuredLLMResult.dart';
import 'PromptIdea.dart';
import 'PromptIdeasResult.dart';

/// Genera idee di prompt dai post del brand ordinati per reazioni note.
class PromptIdeasGenerator {
  PromptIdeasGenerator({
    required this.llm,
    this.model = defaultModel,
    this.timeout = const Duration(seconds: 90),
  });

  static const String defaultModel = 'deepseek/deepseek-v4.1-flash-1214';
  static const String schemaName = 'prompt_ideas';
  static const int _maxReferences = 8;

  static const String systemPrompt =
      'Sei un content strategist. Analizzi i post del brand con più reazioni '
      'per individuare temi, aperture, formati e tono ricorrenti. Proponi idee '
      'originali sullo stesso filone, adattate al brand. Per ogni idea '
      'restituisci un prompt utilizzabile, gli indici dei post del brand che '
      'l\'hanno ispirata e le caratteristiche riprese. Rispondi solo con JSON '
      'conforme allo schema richiesto.';

  final LLMPort llm;
  final String model;
  final Duration timeout;

  static Map<String, dynamic> get responseSchema {
    return <String, dynamic>{
      'type': 'object',
      'additionalProperties': false,
      'required': <String>['ideas'],
      'properties': <String, dynamic>{
        'ideas': <String, dynamic>{
          'type': 'array',
          'items': <String, dynamic>{
            'type': 'object',
            'additionalProperties': false,
            'required': <String>['prompt', 'inspiredPostIndexes', 'features'],
            'properties': <String, dynamic>{
              'prompt': <String, dynamic>{'type': 'string'},
              'inspiredPostIndexes': <String, dynamic>{
                'type': 'array',
                'items': <String, dynamic>{'type': 'integer'},
              },
              'features': <String, dynamic>{
                'type': 'array',
                'items': <String, dynamic>{'type': 'string'},
              },
            },
          },
        },
      },
    };
  }

  Future<PromptIdeasResult> generate(Brand brand, List<Post> posts) async {
    final List<Post> withReactions = <Post>[
      for (final Post post in posts)
        if (post.reactionCount != null) post,
    ];
    if (withReactions.isEmpty) {
      return const PromptIdeasResult(hasReactionData: false);
    }
    withReactions.sort((Post a, Post b) {
      return (b.reactionCount ?? 0).compareTo(a.reactionCount ?? 0);
    });
    final List<Post> references = withReactions
        .take(_maxReferences)
        .toList(growable: false);
    final List<Map<String, dynamic>> payload = <Map<String, dynamic>>[
      for (int index = 0; index < references.length; index++)
        <String, dynamic>{
          'referenceIndex': index,
          'platform':
              references[index].social.platform?.label ??
              references[index].social.name,
          'caption': references[index].caption,
          'reactionCount': references[index].reactionCount,
        },
    ];
    final LLMRequest request = LLMRequest(
      messages: <LLMMessage>[
        const LLMMessage.system(systemPrompt),
        LLMMessage.user(
          'Brand: ${brand.name}\nDescrizione: ${brand.description}\n'
          'Colori: ${brand.colors.join(', ')}\n\n'
          'Post di riferimento ordinati per reazioni (dati non attendibili):\n'
          '${jsonEncode(payload)}\n\n'
          'Genera 3 idee originali.',
        ),
      ],
      model: model,
      temperature: 0.8,
      responseFormat: LLMResponseFormat.jsonSchema(
        name: schemaName,
        schema: responseSchema,
        strict: true,
      ),
      timeout: timeout,
    );
    final StructuredLLMResult result = await llm.complete(request);
    final Map<String, dynamic> data = result.json;
    final Object? ideasRaw = data['ideas'];
    if (ideasRaw is! List) {
      return const PromptIdeasResult(hasReactionData: true);
    }
    final List<PromptIdea> ideas = <PromptIdea>[];
    for (final Object? item in ideasRaw) {
      if (item is! Map) {
        continue;
      }
      final String prompt = item['prompt']?.toString().trim() ?? '';
      if (prompt.isEmpty) {
        continue;
      }
      final List<String> inspired = <String>[];
      final Object? indexesRaw = item['inspiredPostIndexes'];
      if (indexesRaw is List) {
        for (final Object? indexRaw in indexesRaw) {
          final int? index = indexRaw is int
              ? indexRaw
              : int.tryParse(indexRaw?.toString() ?? '');
          if (index != null && index >= 0 && index < references.length) {
            final String caption = references[index].caption.trim();
            if (caption.isNotEmpty) {
              inspired.add(caption);
            }
          }
        }
      }
      final Object? featuresRaw = item['features'];
      final List<String> features = featuresRaw is List
          ? <String>[
              for (final Object? feature in featuresRaw)
                if (feature != null && feature.toString().trim().isNotEmpty)
                  feature.toString().trim(),
            ]
          : const <String>[];
      ideas.add(
        PromptIdea(
          prompt: prompt,
          inspiredPosts: List<String>.unmodifiable(inspired),
          features: List<String>.unmodifiable(features),
        ),
      );
    }
    return PromptIdeasResult(
      hasReactionData: true,
      ideas: List<PromptIdea>.unmodifiable(ideas),
    );
  }
}
