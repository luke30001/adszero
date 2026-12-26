import '../../Fondazione/SocialCollection/Post.dart';
import 'CyberRisk.dart';

/// Riepilogo di dominio dei rischi cyber presenti in un insieme di post.
///
/// Ogni singolo rischio può essere accettato: i rischi accettati non
/// contribuiscono ai rischi attivi e i post con tutti i rischi accettati sono
/// raccolti in [acceptedPosts], visibili solo su richiesta come i post nascosti
/// ([Post.hide]).
class CyberRiskSummary {
  const CyberRiskSummary({
    required this.overall,
    required this.analyzedCount,
    required this.unanalyzedCount,
    required this.riskyPosts,
    required this.acceptedPosts,
    required this.safePosts,
    required this.riskCount,
    required this.acceptedRiskCount,
    required this.severityCounts,
    required this.categoryCounts,
  });

  /// Calcola il riepilogo dei rischi dai [posts].
  factory CyberRiskSummary.fromPosts(List<Post> posts) {
    final List<Post> riskyPosts = <Post>[];
    final List<Post> acceptedPosts = <Post>[];
    final List<Post> safePosts = <Post>[];
    final Map<CyberRiskSeverity, int> severityCounts =
        <CyberRiskSeverity, int>{};
    final Map<CyberRiskCategory, int> categoryCounts =
        <CyberRiskCategory, int>{};
    final Map<Post, int> order = <Post, int>{
      for (int index = 0; index < posts.length; index++) posts[index]: index,
    };
    int analyzedCount = 0;
    int riskCount = 0;
    int acceptedRiskCount = 0;
    CyberRiskSeverity overall = CyberRiskSeverity.none;

    for (final Post post in posts) {
      final CyberRiskAnalysis? analysis = post.cyberRiskAnalysis;
      if (analysis == null) {
        continue;
      }
      analyzedCount++;
      if (analysis.hasRisks) {
        acceptedRiskCount += analysis.acceptedRisks.length;
      } else if (analysis.hasGenericRisk && analysis.accepted) {
        acceptedRiskCount++;
      }
      if (analysis.isFullyAccepted) {
        acceptedPosts.add(post);
        continue;
      }
      if (!analysis.hasActiveRisks) {
        safePosts.add(post);
        continue;
      }
      final CyberRiskSeverity postSeverity = analysis.activeSeverity;
      if (postSeverity.rank > overall.rank) {
        overall = postSeverity;
      }
      riskyPosts.add(post);
      severityCounts[postSeverity] = (severityCounts[postSeverity] ?? 0) + 1;
      for (final CyberRisk risk in analysis.activeRisks) {
        riskCount++;
        categoryCounts[risk.category] =
            (categoryCounts[risk.category] ?? 0) + 1;
      }
    }
    _sort(riskyPosts, order, (CyberRiskAnalysis analysis) {
      return analysis.activeSeverity;
    });
    _sort(acceptedPosts, order, (CyberRiskAnalysis analysis) {
      return analysis.maxSeverity;
    });
    return CyberRiskSummary(
      overall: overall,
      analyzedCount: analyzedCount,
      unanalyzedCount: posts.length - analyzedCount,
      riskyPosts: riskyPosts,
      acceptedPosts: acceptedPosts,
      safePosts: safePosts,
      riskCount: riskCount,
      acceptedRiskCount: acceptedRiskCount,
      severityCounts: severityCounts,
      categoryCounts: categoryCounts,
    );
  }

  static void _sort(
    List<Post> posts,
    Map<Post, int> order,
    CyberRiskSeverity Function(CyberRiskAnalysis analysis) severityOf,
  ) {
    posts.sort((Post a, Post b) {
      final int bySeverity = severityOf(b.cyberRiskAnalysis!).rank
          .compareTo(severityOf(a.cyberRiskAnalysis!).rank);
      if (bySeverity != 0) {
        return bySeverity;
      }
      return (order[a] ?? 0).compareTo(order[b] ?? 0);
    });
  }

  /// Severità massima tra il livello dichiarato e tutti i rischi dell'analisi.
  static CyberRiskSeverity maxSeverity(CyberRiskAnalysis analysis) {
    return analysis.maxSeverity;
  }

  /// Indica se il post presenta rischi non ancora accettati.
  static bool isRiskyPost(Post post) {
    final CyberRiskAnalysis? analysis = post.cyberRiskAnalysis;
    return analysis != null && analysis.hasActiveRisks;
  }

  /// Numero di post con rischi attivi (esclusi quelli con tutti i rischi
  /// accettati).
  static int riskyPostCount(List<Post> posts) {
    int count = 0;
    for (final Post post in posts) {
      if (isRiskyPost(post)) {
        count++;
      }
    }
    return count;
  }

  /// Numero di post con tutti i rischi accettati.
  static int acceptedPostCount(List<Post> posts) {
    int count = 0;
    for (final Post post in posts) {
      final CyberRiskAnalysis? analysis = post.cyberRiskAnalysis;
      if (analysis != null && analysis.isFullyAccepted) {
        count++;
      }
    }
    return count;
  }

  final CyberRiskSeverity overall;
  final int analyzedCount;
  final int unanalyzedCount;

  /// Post con almeno un rischio attivo (non accettato).
  final List<Post> riskyPosts;

  /// Post con tutti i rischi accettati, da mostrare solo su richiesta.
  final List<Post> acceptedPosts;
  final List<Post> safePosts;

  /// Numero di rischi attivi (non accettati).
  final int riskCount;

  /// Numero di rischi accettati, anche parzialmente nello stesso post.
  final int acceptedRiskCount;
  final Map<CyberRiskSeverity, int> severityCounts;
  final Map<CyberRiskCategory, int> categoryCounts;

  /// Indica se esiste almeno un rischio accettato da mostrare su richiesta.
  bool get hasAcceptedRisks => acceptedRiskCount > 0;
}
