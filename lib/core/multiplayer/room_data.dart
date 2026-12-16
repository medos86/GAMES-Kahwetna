/// Données écrites à la création d'une salle (issue #1343).
///
/// [createdAt] est l'horodatage serveur : la fonction planifiée supprime les
/// salles restées en attente trop longtemps (functions/room_cleanup.js).
Map<String, Object?> newRoomData({
  required String uid,
  required String playerId,
  required String name,
  required Object createdAt,
}) {
  return {
    'players': [uid],
    'playerIds': [playerId],
    'names': [name],
    'status': 'waiting',
    'createdAt': createdAt,
  };
}
