import 'dart:convert';

import '../../../ports/ai_media/LLMPort.dart';
import '../../Fondazione/BrandProfile/Brand.dart';
import '../../shared_domain/LLMMessage.dart';
import '../../shared_domain/LLMRequest.dart';
import '../../shared_domain/StructuredLLMResult.dart';
import 'CreativeChatDecision.dart';
import 'CreativeFormat.dart';

/// Agente LLM che interpreta il brief del chatbot e decide se servono
/// chiarimenti oppure se avviare la generazione.
class CreativeChatAgent {
  CreativeChatAgent({
    required this.llm,
    this.model = defaultModel,
    this.timeout = const Duration(seconds: 90),
  });

  static const String defaultModel = 'deepseek/deepseek-v4.1-flash-1214';
  static const String schemaName = 'creative_brief';

  static const String systemPrompt =
      'Sei l\'assistente creativo di AdsSystem. Interpreti il brief dell\'utente '
      'per un post social. Se mancano informazioni necessarie o il brief è '
      'ambiguo, poni domande brevi e concrete (needsClarification true). Se hai '
      'abbastanza informazioni, imposta needsClarification false, scegli il '
      'formato richiesto (image o video) e riassumi il brief. Non generare il '
      'contenuto finale in questo passaggio. Rispondi solo con JSON conforme '
      'allo schema richiesto.';

  final LLMPort llm;
  final String model;
  final Duration timeout;

  static Map<String, dynamic> get responseSchema {
    return <String, dynamic>{
      'type': 'object',
      'additionalProperties': false,
      'required': <String>[
        'needsClarification',
        'questions',
        'format',
        'briefSummary',
      ],
      'properties': <String, dynamic>{
        'needsClarification': <String, dynamic>{'type': 'boolean'},
        'questions': <String, dynamic>{
          'type': 'array',
          'items': <String, dynamic>{'type': 'string'},
        },
        'format': <String, dynamic>{
          'type': 'string',
          'enum': <String>[
            for (final CreativeFormat format in CreativeFormat.values)
              format.wireName,
          ],
        },
        'briefSummary': <String, dynamic>{'type': 'string'},
      },
    };
  }

  /// Valuta la conversazione [messages] nel contesto di [brand].
  Future<CreativeChatDecision> evaluate(
    Brand brand,
    List<LLMMessage> messages,
  ) async {
    final LLMRequest request = LLMRequest(
      messages: <LLMMessage>[
        LLMMessage.system(
          '$systemPrompt\n\nBrand: ${brand.name}\n'
          'Descrizione: ${brand.description}\n'
          'Colori: ${brand.colors.join(', ')}',
        ),
        ...messages,
      ],
      model: model,
      temperature: 0.3,
      responseFormat: LLMResponseFormat.jsonSchema(
        name: schemaName,
        schema: responseSchema,
        strict: true,
      ),
      timeout: timeout,
    );
    final StructuredLLMResult result = await llm.complete(request);
    final Map<String, dynamic> data = result.json;
    final Object? rawQuestions = data['questions'];
    final List<String> questions = rawQuestions is List
        ? <String>[
            for (final Object? item in rawQuestions)
              if (item != null && item.toString().trim().isNotEmpty)
                item.toString().trim(),
          ]
        : const <String>[];
    return CreativeChatDecision(
      needsClarification: data['needsClarification'] == true,
      questions: List<String>.unmodifiable(questions),
      format: CreativeFormat.tryParse(data['format']),
      briefSummary: data['briefSummary']?.toString().trim() ?? '',
    );
  }

  /// Costruisce il transcript JSON da inviare nei test o per debug.
  static String transcript(List<LLMMessage> messages) {
    return jsonEncode(<Map<String, dynamic>>[
      for (final LLMMessage message in messages) message.toJson(),
    ]);
  }
}
