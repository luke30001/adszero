/// Gravità di un rischio reputazionale individuato in un post.
enum ReputationRiskSeverity {
  low('low', 'Bassa', 1),
  medium('medium', 'Media', 2),
  high('high', 'Alta', 3),
  critical('critical', 'Critica', 4);

  const ReputationRiskSeverity(this.wireName, this.label, this.rank);

  final String wireName;
  final String label;
  final int rank;

  static ReputationRiskSeverity tryParse(Object? value) {
    if (value == null) {
      return ReputationRiskSeverity.medium;
    }
    final String normalized = value.toString().trim().toLowerCase();
    for (final ReputationRiskSeverity severity in values) {
      if (severity.wireName == normalized ||
          severity.label.toLowerCase() == normalized) {
        return severity;
      }
    }
    if (normalized == 'basso' || normalized == 'bassa') {
      return ReputationRiskSeverity.low;
    }
    if (normalized == 'alto' || normalized == 'alta') {
      return ReputationRiskSeverity.high;
    }
    if (normalized == 'medio' || normalized == 'media') {
      return ReputationRiskSeverity.medium;
    }
    if (normalized == 'critico' || normalized == 'critica') {
      return ReputationRiskSeverity.critical;
    }
    return ReputationRiskSeverity.medium;
  }
}

/// Elemento del post da correggere per risolvere il rischio.
enum ReputationRiskElement {
  text('text', 'Testo'),
  image('image', 'Immagine'),
  video('video', 'Video');

  const ReputationRiskElement(this.wireName, this.label);

  final String wireName;
  final String label;

  static ReputationRiskElement tryParse(Object? value) {
    if (value == null) {
      return ReputationRiskElement.text;
    }
    final String normalized = value.toString().trim().toLowerCase();
    for (final ReputationRiskElement element in values) {
      if (element.wireName == normalized ||
          element.label.toLowerCase() == normalized) {
        return element;
      }
    }
    if (normalized == 'testo') {
      return ReputationRiskElement.text;
    }
    if (normalized == 'immagine') {
      return ReputationRiskElement.image;
    }
    if (normalized == 'video') {
      return ReputationRiskElement.video;
    }
    return ReputationRiskElement.text;
  }
}

/// Stato di gestione di un rischio reputazionale.
enum ReputationRiskStatus {
  open('open', 'Aperto'),
  accepted('accepted', 'Accettato'),
  fixed('fixed', 'Corretto');

  const ReputationRiskStatus(this.wireName, this.label);

  final String wireName;
  final String label;

  static ReputationRiskStatus tryParse(Object? value) {
    if (value == null) {
      return ReputationRiskStatus.open;
    }
    final String normalized = value.toString().trim().toLowerCase();
    for (final ReputationRiskStatus status in values) {
      if (status.wireName == normalized || status.name == normalized) {
        return status;
      }
    }
    return ReputationRiskStatus.open;
  }
}

/// Singolo rischio reputazionale individuato in un post.
class ReputationRisk {
  const ReputationRisk({
    required this.id,
    required this.problem,
    required this.severity,
    required this.motivation,
    required this.impact,
    required this.element,
    required this.fixSuggestions,
    this.missingData = '',
    this.status = ReputationRiskStatus.open,
  });

  final String id;
  final String problem;
  final ReputationRiskSeverity severity;
  final String motivation;
  final String impact;
  final String missingData;
  final ReputationRiskElement element;
  final List<String> fixSuggestions;
  final ReputationRiskStatus status;

  bool get isOpen => status == ReputationRiskStatus.open;

  ReputationRisk withStatus(ReputationRiskStatus status) {
    return ReputationRisk(
      id: id,
      problem: problem,
      severity: severity,
      motivation: motivation,
      impact: impact,
      element: element,
      fixSuggestions: fixSuggestions,
      missingData: missingData,
      status: status,
    );
  }
}
