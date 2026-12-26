/// Ruolo di un messaggio in una conversazione LLM.
enum LLMRole {
  system,
  user,
  assistant;

  /// Riconosce il ruolo a partire dal nome usato dalle API (es. `user`).
  static LLMRole? fromName(String name) {
    switch (name.trim().toLowerCase()) {
      case 'system':
        return LLMRole.system;
      case 'user':
        return LLMRole.user;
      case 'assistant':
        return LLMRole.assistant;
      default:
        return null;
    }
  }
}

/// Messaggio inviato a un modello LLM.
class LLMMessage {
  const LLMMessage(this.role, this.content);

  /// Messaggio con ruolo [LLMRole.system].
  const LLMMessage.system(String content) : this(LLMRole.system, content);

  /// Messaggio con ruolo [LLMRole.user].
  const LLMMessage.user(String content) : this(LLMRole.user, content);

  /// Messaggio con ruolo [LLMRole.assistant].
  const LLMMessage.assistant(String content) : this(LLMRole.assistant, content);

  /// Ricostruisce un [LLMMessage] da un oggetto JSON.
  factory LLMMessage.fromJson(Map<String, dynamic> source) {
    final Object? roleRaw = source['role'];
    final Object? content = source['content'];
    if (roleRaw is! String || content is! String) {
      throw const FormatException('Messaggio LLM non valido.');
    }
    final LLMRole? role = LLMRole.fromName(roleRaw);
    if (role == null) {
      throw FormatException('Ruolo LLM non supportato: $roleRaw.');
    }
    return LLMMessage(role, content);
  }

  /// Ruolo del messaggio.
  final LLMRole role;

  /// Contenuto testuale del messaggio.
  final String content;

  /// Serializza il messaggio in un oggetto compatibile con le API LLM.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{'role': role.name, 'content': content};
  }
}
