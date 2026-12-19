// Test de parité (#1980) : la durée de vie des invitations côté client (Dart) doit être
// égale à la durée de réservation côté serveur (wallet.js). Sinon le destinataire peut
// accepter une invitation après que la réservation a déjà expiré, ou l'inverse.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { HOLD_DURATION_MS } = require('../wallet');

const root = path.join(__dirname, '..', '..');

function readDart(file) {
  return fs.readFileSync(path.join(root, file), 'utf8');
}

test('TTL d\'invitation (Dart) = réservation de pièces (serveur)', () => {
  const dart = readDart('lib/core/multiplayer/friend_invites.dart');
  const match = dart.match(/const\s+int\s+kInviteTtlSeconds\s*=\s*(\d+)\s*;/);
  assert.ok(match, 'kInviteTtlSeconds introuvable dans friend_invites.dart');
  assert.equal(Number(match[1]) * 1000, HOLD_DURATION_MS);
});

test('le compte à rebours d\'attente utilise la même valeur', () => {
  const countdown = readDart('lib/features/chkobba/online/waiting_countdown.dart');
  assert.match(countdown, /waitingCountdownSeconds\s*=\s*kInviteTtlSeconds\s*;/);
});
