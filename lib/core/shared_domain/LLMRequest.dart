import 'LLMMessage.dart';

/// Tipo di risposta strutturata richiesta al modello.
enum LLMResponseFormatType {
  /// Oggetto JSON generico, senza schema esplicito.
  jsonObject,

  /// Oggetto JSON conforme a uno schema JSON indicato.
  jsonSchema,
}

/// Formato strutturato richiesto per la risposta del modello.
///
/// Usa [LLMResponseFormat.jsonObject] per un oggetto JSON generico oppure
/// [LLMResponseFormat.jsonSchema] per vincolare la risposta a uno schema.
class LLMResponseFormat {
  /// Richiede una risposta come oggetto JSON generico.
  const LLMResponseFormat.jsonObject()
    : type = LLMResponseFormatType.jsonObject,
      name = null,
      schema = null,
      strict = true;

  /// Richiede una risposta conforme allo schema JSON indicato.
  const LLMResponseFormat.jsonSchema({
    required this.name,
    required this.schema,
    this.strict = true,
  }) : type = LLMResponseFormatType.jsonSchema;

  final LLMResponseFormatType type;

  /// Nome dello schema, obbligatorio per [LLMResponseFormatType.jsonSchema].
  final String? name;

  /// Schema JSON della risposta, obbligatorio per
  /// [LLMResponseFormatType.jsonSchema].
  final Map<String, dynamic>? schema;

  /// `true` se il modello deve aderire strettamente allo schema.
  final bool strict;

  /// Verifica che il formato sia completo.
  ///
  /// Lancia [ArgumentError] se manca il nome o lo schema richiesti.
  void validate() {
    if (type != LLMResponseFormatType.jsonSchema) {
      return;
    }
    final String schemaName = name?.trim() ?? '';
    if (schemaName.isEmpty) {
      throw ArgumentError.value(
        name,
        'name',
        'Nome dello schema JSON mancante.',
      );
    }
    if (schema == null) {
      throw ArgumentError.value(schema, 'schema', 'Schema JSON mancante.');
    }
  }

  /// Serializza il formato nel payload atteso dalle API LLM.
  Map<String, dynamic> toJson() {
    validate();
    switch (type) {
      case LLMResponseFormatType.jsonObject:
        return <String, dynamic>{'type': 'json_object'};
      case LLMResponseFormatType.jsonSchema:
        return <String, dynamic>{
          'type': 'json_schema',
          'json_schema': <String, dynamic>{
            'name': name!.trim(),
            'strict': strict,
            'schema': schema,
          },
        };
    }
  }
}

/// Richiesta inviata a un modello LLM tramite una porta `LLMPort`.
class LLMRequest {
  LLMRequest({
    required List<LLMMessage> messages,
    String? model,
    this.temperature,
    this.maxTokens,
    this.responseFormat,
    this.timeout,
  }) : messages = List<LLMMessage>.unmodifiable(messages),
       model = _normalizeOptional(model) {
    if (this.messages.isEmpty) {
      throw ArgumentError.value(
        messages,
        'messages',
        'La richiesta deve contenere almeno un messaggio.',
      );
    }
    for (final LLMMessage message in this.messages) {
      if (message.content.trim().isEmpty) {
        throw ArgumentError.value(
          message.content,
          'messages',
          'Il contenuto di un messaggio LLM non può essere vuoto.',
        );
      }
    }
    final double? temperature = this.temperature;
    if (temperature != null && (temperature < 0 || temperature > 2)) {
      throw ArgumentError.value(
        temperature,
        'temperature',
        'La temperatura deve essere compresa tra 0 e 2.',
      );
    }
    final int? maxTokens = this.maxTokens;
    if (maxTokens != null && maxTokens <= 0) {
      throw ArgumentError.value(
        maxTokens,
        'maxTokens',
        'maxTokens deve essere maggiore di zero.',
      );
    }
    responseFormat?.validate();
    final Duration? timeout = this.timeout;
    if (timeout != null && timeout <= Duration.zero) {
      throw ArgumentError.value(
        timeout,
        'timeout',
        'Il timeout deve essere maggiore di zero.',
      );
    }
  }

  /// Crea una richiesta con un eventuale messaggio di sistema e un prompt
  /// utente.
  factory LLMRequest.prompt(
    String prompt, {
    String? systemPrompt,
    String? model,
    double? temperature,
    int? maxTokens,
    LLMResponseFormat? responseFormat,
    Duration? timeout,
  }) {
    return LLMRequest(
      messages: <LLMMessage>[
        if (systemPrompt != null && systemPrompt.trim().isNotEmpty)
          LLMMessage.system(systemPrompt),
        LLMMessage.user(prompt),
      ],
      model: model,
      temperature: temperature,
      maxTokens: maxTokens,
      responseFormat: responseFormat,
      timeout: timeout,
    );
  }

  /// Messaggi della conversazione, in ordine.
  final List<LLMMessage> messages;

  /// Modello da usare; se assente l'adapter usa il proprio modello predefinito.
  final String? model;

  /// Temperatura di campionamento, compresa tra 0 e 2.
  final double? temperature;

  /// Numero massimo di token generati.
  final int? maxTokens;

  /// Formato strutturato richiesto per la risposta.
  final LLMResponseFormat? responseFormat;

  /// Timeout della richiesta; se assente l'adapter usa il proprio default.
  final Duration? timeout;

  static String? _normalizeOptional(String? value) {
    if (value == null) {
      return null;
    }
    final String trimmed = value.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(value, 'model', 'Modello LLM vuoto.');
    }
    return trimmed;
  }
}
