/// Consumo di token di una richiesta LLM.
class LLMUsage {
  const LLMUsage({
    this.promptTokens = 0,
    this.completionTokens = 0,
    this.totalTokens = 0,
  });

  /// Costruisce l'uso a partire dal blocco `usage` di una risposta LLM.
  ///
  /// Se i campi non sono presenti restituisce valori pari a zero.
  factory LLMUsage.fromJson(Object? source) {
    if (source is! Map) {
      return const LLMUsage();
    }
    final int promptTokens =
        _intValue(source['prompt_tokens']) ??
        _intValue(source['input_tokens']) ??
        0;
    final int completionTokens =
        _intValue(source['completion_tokens']) ??
        _intValue(source['output_tokens']) ??
        0;
    final int totalTokens =
        _intValue(source['total_tokens']) ?? (promptTokens + completionTokens);
    return LLMUsage(
      promptTokens: promptTokens,
      completionTokens: completionTokens,
      totalTokens: totalTokens,
    );
  }

  final int promptTokens;
  final int completionTokens;
  final int totalTokens;

  static int? _intValue(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value.trim());
    }
    return null;
  }
}

/// Risposta strutturata restituita da un modello LLM.
class StructuredLLMResult {
  const StructuredLLMResult({
    required this.content,
    this.data,
    required this.model,
    this.finishReason,
    this.usage = const LLMUsage(),
  });

  /// Testo completo restituito dal modello.
  final String content;

  /// Oggetto JSON estratto da [content], oppure `null` se [content] non è
  /// un oggetto JSON valido.
  final Map<String, dynamic>? data;

  /// Modello che ha generato la risposta.
  final String model;

  /// Motivo di termine indicato dall'API (es. `stop`, `length`).
  final String? finishReason;

  /// Consumo di token della richiesta.
  final LLMUsage usage;

  /// `true` se [content] contiene un oggetto JSON strutturato.
  bool get isStructured => data != null;

  /// Restituisce l'oggetto JSON strutturato.
  ///
  /// Lancia [FormatException] se la risposta non contiene un oggetto JSON.
  Map<String, dynamic> get json {
    final Map<String, dynamic>? value = data;
    if (value == null) {
      throw const FormatException('Risposta LLM priva di JSON strutturato.');
    }
    return value;
  }
}
