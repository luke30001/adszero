import 'PromptIdea.dart';

/// Esito della generazione di idee prompt.
class PromptIdeasResult {
  const PromptIdeasResult({
    required this.hasReactionData,
    this.ideas = const <PromptIdea>[],
  });

  /// `false` se nessun post del brand ha un conteggio reazioni noto.
  final bool hasReactionData;
  final List<PromptIdea> ideas;
}
