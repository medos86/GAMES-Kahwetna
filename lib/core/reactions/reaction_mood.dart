/// Humeurs des réactions de l'iguane (#759).
///
/// Chaque humeur correspond à une des trois animations WebP transparentes.
enum ReactionMood {
  angry,
  laugh,
  cry,
  surprise,
  kiss,
  disgust,
  thinking,
  shock,
  shush,
}

/// Nom de fichier (sans extension) de l'animation de chaque humeur.
const Map<ReactionMood, String> reactionAssetNames = {
  ReactionMood.angry: 'fache',
  ReactionMood.laugh: 'content',
  ReactionMood.cry: 'fache',
  ReactionMood.surprise: 'surpris',
  ReactionMood.kiss: 'content',
  ReactionMood.disgust: 'fache',
  ReactionMood.thinking: 'surpris',
  ReactionMood.shock: 'surpris',
  ReactionMood.shush: 'surpris',
};

extension ReactionMoodAsset on ReactionMood {
  /// Chemin de l'animation, déclarée dans le pubspec.
  String get assetPath =>
      'assets/images/iguane/${reactionAssetNames[this]}.webp';
}
