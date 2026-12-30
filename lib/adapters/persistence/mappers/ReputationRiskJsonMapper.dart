import '../../../core/AnalisiCrescita/ReputationRisk/ReputationRisk.dart';

/// Mappa i rischi reputazionali tra dominio e JSON.
class ReputationRiskJsonMapper {
  const ReputationRiskJsonMapper._();

  static ReputationRisk fromJson(Map<String, dynamic> source) {
    return ReputationRisk(
      id: _text(source['id'] ?? source['riskId']),
      problem: _text(source['problem']),
      severity: ReputationRiskSeverity.tryParse(source['severity']),
      motivation: _text(source['motivation']),
      impact: _text(source['impact']),
      missingData: _text(source['missingData']),
      element: ReputationRiskElement.tryParse(source['element']),
      fixSuggestions: _stringList(
        source['fixSuggestions'] ?? source['recommendations'],
      ),
      status: ReputationRiskStatus.tryParse(source['status']),
    );
  }

  static Map<String, dynamic> toJson(ReputationRisk risk) {
    return <String, dynamic>{
      'id': risk.id,
      'problem': risk.problem,
      'severity': risk.severity.wireName,
      'motivation': risk.motivation,
      'impact': risk.impact,
      'missingData': risk.missingData,
      'element': risk.element.wireName,
      'fixSuggestions': risk.fixSuggestions,
      'status': risk.status.wireName,
    };
  }

  static List<ReputationRisk> listFromJson(Object? raw) {
    if (raw is! List) {
      return const <ReputationRisk>[];
    }
    final List<ReputationRisk> risks = <ReputationRisk>[];
    for (final Object? item in raw) {
      if (item is Map) {
        risks.add(fromJson(Map<String, dynamic>.from(item)));
      }
    }
    return List<ReputationRisk>.unmodifiable(risks);
  }

  static List<Map<String, dynamic>> listToJson(List<ReputationRisk> risks) {
    return <Map<String, dynamic>>[
      for (final ReputationRisk risk in risks) toJson(risk),
    ];
  }

  static String _text(Object? value) => value == null ? '' : value.toString().trim();

  static List<String> _stringList(Object? raw) {
    if (raw is! List) {
      return const <String>[];
    }
    return List<String>.unmodifiable(<String>[
      for (final Object? item in raw)
        if (item != null && item.toString().trim().isNotEmpty)
          item.toString().trim(),
    ]);
  }
}
