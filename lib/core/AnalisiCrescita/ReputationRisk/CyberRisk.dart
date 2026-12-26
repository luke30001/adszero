/// Livello di severità di un rischio cyber.
enum CyberRiskSeverity {
  none(0, 'none', 'Nessun rischio'),
  low(1, 'low', 'Basso'),
  medium(2, 'medium', 'Medio'),
  high(3, 'high', 'Alto'),
  critical(4, 'critical', 'Critico');

  const CyberRiskSeverity(this.rank, this.wireName, this.label);

  final int rank;
  final String wireName;
  final String label;

  static CyberRiskSeverity? tryParse(Object? value) {
    if (value == null) {
      return null;
    }
    final String normalized = _normalizeText(value.toString());
    for (final CyberRiskSeverity severity in values) {
      if (_matchesNormalized(normalized, severity.wireName)) {
        return severity;
      }
    }
    return null;
  }
}

/// Categoria di rischio cyber.
enum CyberRiskCategory {
  personalData('personal_data', 'Dati personali'),
  geolocation('geolocation', 'Geolocalizzazione'),
  credentials('credentials', 'Credenziali e segreti'),
  socialEngineering('social_engineering', 'Ingegneria sociale'),
  maliciousLinks('malicious_links', 'Link sospetti'),
  operationalSecurity('operational_security', 'Sicurezza operativa'),
  brandReputation('brand_reputation', 'Reputazione del brand'),
  legalCompliance('legal_compliance', 'Conformità legale'),
  harmfulContent('harmful_content', 'Contenuti dannosi'),
  other('other', 'Altro');

  const CyberRiskCategory(this.wireName, this.label);

  final String wireName;
  final String label;

  static CyberRiskCategory? tryParse(Object? value) {
    if (value == null) {
      return null;
    }
    final String normalized = _normalizeText(value.toString());
    for (final CyberRiskCategory category in values) {
      if (_matchesNormalized(normalized, category.wireName)) {
        return category;
      }
    }
    return null;
  }
}

/// Singolo rischio cyber individuato in un post.
class CyberRisk {
  const CyberRisk({
    required this.category,
    required this.severity,
    required this.description,
    required this.evidence,
    required this.recommendation,
    this.accepted = false,
  });

  final CyberRiskCategory category;
  final CyberRiskSeverity severity;
  final String description;
  final String evidence;
  final String recommendation;

  /// Indica che questo singolo rischio è stato accettato esplicitamente.
  final bool accepted;

  /// Restituisce una copia del rischio con lo stato di accettazione indicato.
  CyberRisk withAccepted(bool accepted) {
    return CyberRisk(
      category: category,
      severity: severity,
      description: description,
      evidence: evidence,
      recommendation: recommendation,
      accepted: accepted,
    );
  }
}

/// Analisi strutturata dei rischi cyber di un post.
///
/// Ogni rischio in [risks] può essere accettato singolarmente tramite
/// [acceptRisk]. I rischi accettati vengono esclusi dai rischi attivi ma
/// restano consultabili e revocabili.
class CyberRiskAnalysis {
  const CyberRiskAnalysis({
    required this.riskLevel,
    required this.summary,
    required this.risks,
    this.accepted = false,
  });

  final CyberRiskSeverity riskLevel;
  final String summary;
  final List<CyberRisk> risks;

  /// Accettazione a livello di analisi, usata solo per il rischio generico
  /// quando [risks] è vuota ma [riskLevel] segnala comunque un rischio.
  final bool accepted;

  bool get hasRisks => risks.isNotEmpty;

  /// Rischio dichiarato senza dettagli sui singoli rischi.
  bool get hasGenericRisk =>
      risks.isEmpty && riskLevel != CyberRiskSeverity.none;

  /// Rischi non ancora accettati.
  List<CyberRisk> get activeRisks =>
      risks.where((CyberRisk risk) => !risk.accepted).toList(growable: false);

  /// Rischi accettati esplicitamente.
  List<CyberRisk> get acceptedRisks =>
      risks.where((CyberRisk risk) => risk.accepted).toList(growable: false);

  /// Indica se restano rischi attivi (non accettati).
  bool get hasActiveRisks {
    if (hasRisks) {
      return activeRisks.isNotEmpty;
    }
    return hasGenericRisk && !accepted;
  }

  /// Indica se tutti i rischi dell'analisi sono stati accettati.
  bool get isFullyAccepted {
    if (hasRisks) {
      return activeRisks.isEmpty;
    }
    return hasGenericRisk && accepted;
  }

  /// Severità massima tra il livello dichiarato e tutti i singoli rischi.
  CyberRiskSeverity get maxSeverity {
    CyberRiskSeverity result = riskLevel;
    for (final CyberRisk risk in risks) {
      if (risk.severity.rank > result.rank) {
        result = risk.severity;
      }
    }
    return result;
  }

  /// Severità massima considerando solo i rischi attivi.
  CyberRiskSeverity get activeSeverity {
    if (!hasActiveRisks) {
      return CyberRiskSeverity.none;
    }
    if (hasGenericRisk) {
      return riskLevel;
    }
    CyberRiskSeverity result = CyberRiskSeverity.none;
    for (final CyberRisk risk in activeRisks) {
      if (risk.severity.rank > result.rank) {
        result = risk.severity;
      }
    }
    if (acceptedRisks.isEmpty && riskLevel.rank > result.rank) {
      result = riskLevel;
    }
    return result;
  }

  /// Restituisce una copia dell'analisi con il rischio [index] accettato o
  /// meno.
  CyberRiskAnalysis acceptRisk(int index, bool accepted) {
    if (index < 0 || index >= risks.length) {
      return this;
    }
    final List<CyberRisk> updated = List<CyberRisk>.of(risks);
    updated[index] = updated[index].withAccepted(accepted);
    return CyberRiskAnalysis(
      riskLevel: riskLevel,
      summary: summary,
      risks: List<CyberRisk>.unmodifiable(updated),
      accepted: this.accepted,
    );
  }

  /// Restituisce una copia con tutti i rischi accettati (o revocati).
  CyberRiskAnalysis acceptAllRisks(bool accepted) {
    return CyberRiskAnalysis(
      riskLevel: riskLevel,
      summary: summary,
      risks: List<CyberRisk>.unmodifiable(
        risks.map((CyberRisk risk) => risk.withAccepted(accepted)),
      ),
      accepted: risks.isEmpty ? accepted : this.accepted,
    );
  }

  /// Restituisce una copia con lo stato di accettazione del rischio generico.
  CyberRiskAnalysis withGenericAccepted(bool accepted) {
    return CyberRiskAnalysis(
      riskLevel: riskLevel,
      summary: summary,
      risks: risks,
      accepted: accepted,
    );
  }
}

String _normalizeText(String value) {
  return value.trim().toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
}

bool _matchesNormalized(String normalized, String wireName) {
  return normalized == wireName ||
      normalized.replaceAll('_', '') == wireName.replaceAll('_', '');
}
