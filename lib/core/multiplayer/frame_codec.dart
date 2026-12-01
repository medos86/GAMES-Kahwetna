import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'message_protocol.dart';

/// Taille de l'en-tête de chaque trame : identifiant, index, total.
const int kFrameHeaderBytes = 3;

/// Nombre maximal de trames pour un même message (un octet pour le total).
const int kMaxFramesPerMessage = 255;

/// Morceau d'un message, de taille compatible avec un paquet BLE.
class Frame {
  const Frame({
    required this.messageId,
    required this.index,
    required this.total,
    required this.payload,
  });

  final int messageId;
  final int index;
  final int total;
  final Uint8List payload;

  /// Octets de la trame : en-tête de trois octets suivi du morceau.
  Uint8List toBytes() {
    final out = Uint8List(kFrameHeaderBytes + payload.length);
    out[0] = messageId;
    out[1] = index;
    out[2] = total;
    out.setRange(kFrameHeaderBytes, out.length, payload);
    return out;
  }

  /// Lit une trame reçue. Lève [ProtocolException] si elle est tronquée
  /// ou si son index est incohérent avec le total.
  static Frame fromBytes(Uint8List bytes) {
    if (bytes.length < kFrameHeaderBytes) {
      throw const ProtocolException('trame tronquée');
    }
    final total = bytes[2];
    final index = bytes[1];
    if (total == 0 || index >= total) {
      throw const ProtocolException('index de trame incohérent');
    }
    return Frame(
      messageId: bytes[0],
      index: index,
      total: total,
      payload: Uint8List.fromList(bytes.sublist(kFrameHeaderBytes)),
    );
  }
}

/// Découpe un message en trames de au plus [maxFrameBytes] octets.
///
/// Le message est d'abord encodé en UTF-8 : la taille est comptée en octets,
/// comme sur le lien BLE.
List<Frame> splitMessage(
  String message, {
  required int messageId,
  int maxFrameBytes = 20,
}) {
  if (maxFrameBytes <= kFrameHeaderBytes) {
    throw ArgumentError.value(
      maxFrameBytes,
      'maxFrameBytes',
      'doit dépasser $kFrameHeaderBytes octets',
    );
  }
  if (messageId < 0 || messageId > 255) {
    throw ArgumentError.value(
      messageId,
      'messageId',
      'doit tenir sur un octet',
    );
  }
  final bytes = utf8.encode(message);
  final chunkSize = maxFrameBytes - kFrameHeaderBytes;
  final total = bytes.isEmpty
      ? 1
      : (bytes.length + chunkSize - 1) ~/ chunkSize;
  if (total > kMaxFramesPerMessage) {
    throw ArgumentError.value(
      message.length,
      'message',
      'trop long pour $kMaxFramesPerMessage trames',
    );
  }
  final frames = <Frame>[];
  for (var i = 0; i < total; i++) {
    final start = i * chunkSize;
    final end = math.min(start + chunkSize, bytes.length);
    frames.add(
      Frame(
        messageId: messageId,
        index: i,
        total: total,
        payload: Uint8List.fromList(bytes.sublist(start, end)),
      ),
    );
  }
  return frames;
}

/// Reconstitue les messages à partir de leurs trames, dans n'importe quel
/// ordre. Une trame déjà reçue est ignorée.
class FrameReassembler {
  final Map<int, _PendingMessage> _pending = {};

  /// Ajoute une trame. Renvoie le message complet quand la dernière trame
  /// arrive, sinon `null`.
  String? add(Frame frame) {
    final pending = _pending.putIfAbsent(
      frame.messageId,
      () => _PendingMessage(frame.total),
    );
    if (pending.total != frame.total) {
      _pending.remove(frame.messageId);
      throw const ProtocolException('total de trames incohérent');
    }
    if (pending.parts[frame.index] != null) {
      return null;
    }
    pending.parts[frame.index] = frame.payload;
    if (pending.parts.any((part) => part == null)) {
      return null;
    }
    _pending.remove(frame.messageId);
    final builder = BytesBuilder();
    for (final part in pending.parts) {
      builder.add(part!);
    }
    try {
      return utf8.decode(builder.takeBytes());
    } on FormatException {
      throw const ProtocolException('message non UTF-8');
    }
  }

  /// Nombre de messages dont il manque encore des trames.
  int get pendingCount => _pending.length;
}

class _PendingMessage {
  _PendingMessage(this.total) : parts = List<Uint8List?>.filled(total, null);

  final int total;
  final List<Uint8List?> parts;
}
