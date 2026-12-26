import 'CyberRisk.dart';

/// Converte la risposta JSON del modello in tipi di dominio.
class CyberRiskAnalysisParser {
  const CyberRiskAnalysisParser._();

  /// Ricostruisce una [CyberRiskAnalysis] da un oggetto JSON.
  static CyberRiskAnalysis parse(Map<String, dynamic> source) {
    final List<CyberRisk> risks = <CyberRisk>[];
    final Object? rawRisks = source['risks'];
    if (rawRisks is List) {
      for (final Object? item in rawRisks) {
        if (item is Map) {
          risks.add(_parseRisk(Map<String, dynamic>.from(item)));
        }
      }
    }
    final CyberRiskSeverity computed = risks.isEmpty
        ? CyberRiskSeverity.none
        : risks
              .map((CyberRisk risk) => risk.severity)
              .reduce(
                (CyberRiskSeverity a, CyberRiskSeverity b) =>
                    a.rank >= b.rank ? a : b,
              );
    final CyberRiskSeverity? parsed = CyberRiskSeverity.tryParse(
      source['riskLevel'] ?? source['risk_level'] ?? source['severity'],
    );
    final CyberRiskSeverity riskLevel = parsed == null
        ? computed
        : (parsed == CyberRiskSeverity.none && risks.isNotEmpty
              ? computed
              : parsed);
    return CyberRiskAnalysis(
      riskLevel: riskLevel,
      summary: _text(source['summary'] ?? source['description']),
      risks: List<CyberRisk>.unmodifiable(risks),
      accepted: source['accepted'] == true,
    );
  }

  static CyberRisk _parseRisk(Map<String, dynamic> source) {
    return CyberRisk(
      category:
          CyberRiskCategory.tryParse(source['category']) ??
          CyberRiskCategory.other,
      severity:
          _riskSeverity(CyberRiskSeverity.tryParse(source['severity'])) ??
          CyberRiskSeverity.medium,
      description: _text(source['description']),
      evidence: _text(source['evidence']),
      recommendation: _text(source['recommendation']),
      accepted: source['accepted'] == true,
    );
  }

  static CyberRiskSeverity? _riskSeverity(CyberRiskSeverity? severity) {
    if (severity == null || severity == CyberRiskSeverity.none) {
      return null;
    }
    return severity;
  }

  static String _text(Object? value) {
    if (value == null) {
      return '';
    }
    return value.toString().trim();
  }
}
