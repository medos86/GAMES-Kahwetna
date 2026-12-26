import 'ad_consent.dart';

/// Public visé par l'application (issues #467, #2228).
///
/// - [allAges] : réglage actuel. L'application ne demande pas l'âge : seules des
///   pubs non personnalisées sont servies.
/// - [thirteenPlus] : pubs personnalisées si consentement UMP (suppose un public
///   13+ garanti par un autre moyen).
enum AdAudience { thirteenPlus, allAges }

/// Règles de ciblage selon le public. Logique pure, sans SDK.
///
/// Passer de « tous âges » à 13+ ne change que cette valeur : le reste du code reste identique.
class AdAudienceRules {
  const AdAudienceRules({this.audience = AdAudience.allAges});

  /// Réglage en vigueur.
  static const AdAudienceRules current =
      AdAudienceRules(audience: AdAudience.allAges);

  final AdAudience audience;

  /// `true` seulement si le public est 13+ et que le joueur a accordé son consentement.
  bool allowPersonalizedAds(AdConsentState consent) {
    return audience == AdAudience.thirteenPlus &&
        consent == AdConsentState.granted;
  }
}
