// Vérification des callbacks AdMob « server-side verification » (issue #1891).
//
// Le réseau de pubs appelle notre URL après une vidéo vue, avec les paramètres dans
// l'ordre alphabétique ; `signature` et `key_id` sont toujours les deux derniers.
// La signature ECDSA-SHA256 (DER) couvre tout ce qui précède « &signature= », octets bruts.
// Clés publiques : https://gstatic.com/admob/reward/verifier-keys.json (champ `pem`).

const crypto = require('node:crypto');

/// Découpe la query brute en paramètres, sans décoder ce qui est signé.
function parseQuery(rawQuery) {
  const params = {};
  for (const part of rawQuery.split('&')) {
    const eq = part.indexOf('=');
    if (eq < 0) continue;
    params[decodeURIComponent(part.slice(0, eq))] = decodeURIComponent(part.slice(eq + 1));
  }
  return params;
}

/// Vérifie la signature. [keys] : tableau { keyId, pem }. Renvoie les paramètres si valide, sinon null.
function verifySsvQuery(rawQuery, keys) {
  const marker = '&signature=';
  const at = rawQuery.indexOf(marker);
  if (at < 0) return null;

  const message = Buffer.from(rawQuery.slice(0, at), 'utf8');
  const tail = parseQuery(rawQuery.slice(at + 1));
  const key = keys.find((k) => String(k.keyId) === tail.key_id);
  if (!key || !tail.signature) return null;

  const sig = Buffer.from(tail.signature.replace(/-/g, '+').replace(/_/g, '/'), 'base64');
  const ok = crypto.verify('sha256', message, { key: key.pem, dsaEncoding: 'der' }, sig);
  if (!ok) return null;

  return parseQuery(rawQuery.slice(0, at));
}

module.exports = { verifySsvQuery, parseQuery };
