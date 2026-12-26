import '../../../core/AnalisiCrescita/ReputationRisk/CyberRisk.dart';
import '../../../core/AnalisiCrescita/ReputationRisk/CyberRiskAnalysisParser.dart';

/// Mappa le analisi dei rischi cyber tra dominio e JSON.
class CyberRiskJsonMapper {
  const CyberRiskJsonMapper._();

  static CyberRiskAnalysis fromJson(Map<String, dynamic> source) {
    return CyberRiskAnalysisParser.parse(source);
  }

  static Map<String, dynamic> toJson(CyberRiskAnalysis analysis) {
    return <String, dynamic>{
      'riskLevel': analysis.riskLevel.wireName,
      'summary': analysis.summary,
      'accepted': analysis.accepted,
      'risks': <Map<String, dynamic>>[
        for (final CyberRisk risk in analysis.risks)
          <String, dynamic>{
            'category': risk.category.wireName,
            'severity': risk.severity.wireName,
            'description': risk.description,
            'evidence': risk.evidence,
            'recommendation': risk.recommendation,
            'accepted': risk.accepted,
          },
      ],
    };
  }
}
