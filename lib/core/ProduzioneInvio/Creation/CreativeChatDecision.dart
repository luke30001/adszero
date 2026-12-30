import 'CreativeFormat.dart';

/// Decisione dell'agente LLM sul brief conversazionale.
class CreativeChatDecision {
  const CreativeChatDecision({
    required this.needsClarification,
    required this.format,
    required this.briefSummary,
    this.questions = const <String>[],
  });

  final bool needsClarification;
  final List<String> questions;
  final CreativeFormat format;
  final String briefSummary;

  String get questionsText => questions.join('\n');
}
