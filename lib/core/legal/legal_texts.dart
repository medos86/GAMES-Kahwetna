import '../i18n/app_language.dart';

/// Textes légaux (issue #2229). Toute modification de fond impose d'augmenter
/// `kTermsVersion`. Copie publique : docs/TERMS.md et docs/PRIVACY.md.
enum LegalDocument { terms, privacy }

/// Adresse de contact publiée (magasins : Apple 1.2).
const String kContactUrl = 'https://github.com/medos86/GAMES-Kahwetna/issues';

String legalText(LegalDocument doc, AppLanguage language) {
  final terms = doc == LegalDocument.terms;
  return switch (language) {
    AppLanguage.fr => terms ? _termsFr : _privacyFr,
    AppLanguage.en => terms ? _termsEn : _privacyEn,
    AppLanguage.ar => terms ? _termsAr : _privacyAr,
  };
}

const String _termsFr = '''
Igua Fans est un jeu de cartes et de société édité par MB Technologies. En cochant la case, vous acceptez ces conditions.

1. Jeu loyal. Pas de triche, de robot ni d'exploitation d'une faille.

2. Respect. Aucun pseudo ou comportement injurieux, haineux, sexuel, menaçant ou usurpant une identité. Tolérance zéro : un contenu ou un compte abusif peut être supprimé ou bloqué.

3. Signalement. Vous pouvez signaler ou bloquer un joueur, ou nous contacter.

4. Pièces. Les pièces sont virtuelles, sans valeur réelle, non échangeables contre de l'argent. Aucun jeu d'argent.

5. Publicité. Le jeu gratuit affiche des publicités.

6. Responsabilité. Le jeu est fourni en l'état ; il peut évoluer ou être interrompu. Vos droits légaux de consommateur restent inchangés.

7. Fin. Vous pouvez supprimer votre compte à tout moment dans les Paramètres.

Contact : $kContactUrl
''';

const String _privacyFr = '''
Responsable : MB Technologies.

Données traitées pour jouer en ligne (Google Firebase) : identifiant de compte anonyme, pseudo, avatar, code ami, amis, blocages, signalements, parties, solde de pièces, jeton de notification et langue.

Publicité (Google AdMob) : identifiant publicitaire et données techniques de l'appareil. Seules des publicités non personnalisées sont demandées.

Sur votre appareil : réglages, parties en cours, acceptation des conditions.

Partage : ces prestataires Google uniquement. Vos données ne sont pas vendues.

Conservation et suppression : « Supprimer mon compte » dans les Paramètres efface vos données en ligne. Les signalements sont conservés le temps de la modération.

Vos droits : accès, rectification, suppression, opposition. Le jeu n'est pas destiné aux enfants de moins de 13 ans.

Contact : $kContactUrl
''';

const String _termsEn = '''
Igua Fans is a card and board game published by MB Technologies. By ticking the box, you accept these terms.

1. Fair play. No cheating, bots or exploiting bugs.

2. Respect. No insulting, hateful, sexual, threatening or impersonating names or behaviour. Zero tolerance: abusive content or accounts may be removed or blocked.

3. Reporting. You can report or block a player, or contact us.

4. Coins. Coins are virtual, have no real value and cannot be exchanged for money. No gambling.

5. Ads. The free game shows ads.

6. Liability. The game is provided as is; it may change or stop. Your statutory consumer rights are unaffected.

7. Ending. You can delete your account at any time in Settings.

Contact: $kContactUrl
''';

const String _privacyEn = '''
Controller: MB Technologies.

Data used for online play (Google Firebase): anonymous account ID, nickname, avatar, friend code, friends, blocks, reports, games, coin balance, notification token and language.

Advertising (Google AdMob): advertising ID and technical device data. Only non-personalised ads are requested.

On your device: settings, saved games, acceptance of the terms.

Sharing: these Google providers only. Your data is not sold.

Retention and deletion: "Delete my account" in Settings erases your online data. Reports are kept while moderation needs them.

Your rights: access, correction, deletion, objection. The game is not intended for children under 13.

Contact: $kContactUrl
''';

const String _termsAr = '''
Igua Fans لعبة ورق وطاولة من نشر MB Technologies. بوضع علامة في المربع فإنك تقبل هذه الشروط.

1. اللعب النزيه: ممنوع الغش أو استعمال البرامج الآلية أو استغلال الثغرات.

2. الاحترام: ممنوع أي اسم أو سلوك مسيء أو يحض على الكراهية أو جنسي أو مهدِّد أو منتحل لهوية. لا تسامح مطلقًا: يمكن حذف أو حظر المحتوى أو الحساب المسيء.

3. الإبلاغ: يمكنك الإبلاغ عن لاعب أو حظره أو الاتصال بنا.

4. النقود: افتراضية بلا قيمة حقيقية ولا تُستبدل بالمال. لا قمار.

5. الإعلانات: اللعبة المجانية تعرض إعلانات.

6. المسؤولية: اللعبة مقدَّمة كما هي وقد تتغير أو تتوقف. حقوقك القانونية كمستهلك محفوظة.

7. الإنهاء: يمكنك حذف حسابك في أي وقت من الإعدادات.

الاتصال: $kContactUrl
''';

const String _privacyAr = '''
المسؤول: MB Technologies.

بيانات اللعب عبر الإنترنت (Google Firebase): معرّف حساب مجهول، الاسم المستعار، الصورة، رمز الصديق، الأصدقاء، الحظر، البلاغات، المباريات، رصيد النقود، رمز الإشعارات واللغة.

الإعلانات (Google AdMob): معرّف الإعلانات وبيانات تقنية للجهاز. لا تُطلب سوى إعلانات غير مخصّصة.

على جهازك: الإعدادات، المباريات المحفوظة، قبول الشروط.

المشاركة: مع مزوّدي Google هؤلاء فقط. لا نبيع بياناتك.

الحذف: «حذف حسابي» في الإعدادات يمحو بياناتك على الإنترنت. تُحفظ البلاغات ما دامت المراجعة تحتاجها.

حقوقك: الاطلاع والتصحيح والحذف والاعتراض. اللعبة غير موجهة للأطفال دون 13 سنة.

الاتصال: $kContactUrl
''';
