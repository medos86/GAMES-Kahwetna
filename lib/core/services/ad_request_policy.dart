import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_audience.dart';
import 'ad_consent.dart';

/// Requête pub pour le consentement donné (issues #569, #2228).
///
/// Personnalisée seulement si le public retenu le permet et si le consentement
/// UMP est accordé. Avec le public « tous âges », elle ne l'est jamais.
AdRequest adRequestFor({
  required AdConsentState consent,
  AdAudienceRules rules = AdAudienceRules.current,
}) {
  return AdRequest(nonPersonalizedAds: !rules.allowPersonalizedAds(consent));
}

/// Requête pub courante, lue au moment de la demande (bannière, interstitiel,
/// vidéo récompensée).
AdRequest currentAdRequest() {
  return adRequestFor(consent: ConsentService.instance.state.value);
}
