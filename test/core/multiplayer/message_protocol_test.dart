import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/frame_codec.dart';
import 'package:kahwetne/core/multiplayer/message_protocol.dart';

void main() {
  group('encodage des enveloppes', () {
    final messages = <GameMessage>[
      const MoveMessage(cardId: 'carreau-7'),
      const DrawMessage(),
      const RoundEndMessage(winnerId: 'joueur-2'),
      const AbandonMessage(),
      const PingMessage(),
    ];

    for (final message in messages) {
      test('aller-retour sans perte pour ${message.type}', () {
        final original = Envelope(seq: 42, body: message);
        final decoded = decodeEnvelope(encodeEnvelope(original));

        expect(decoded.seq, 42);
        expect(decoded.body.type, message.type);
        expect(decoded.body.toJson(), message.toJson());
      });
    }

    test('le JSON contient la version du protocole', () {
      final raw = encodeEnvelope(
        const Envelope(seq: 1, body: PingMessage()),
      );
      final map = jsonDecode(raw) as Map<String, dynamic>;

      expect(map['v'], kProtocolVersion);
      expect(map['t'], 'ping');
    });
  });

  group('cas limites du décodage', () {
    test('JSON invalide ou tronqué', () {
      expect(
        () => decodeEnvelope('{"v":1,"s":1,"t":"ping"'),
        throwsA(isA<ProtocolException>()),
      );
    });

    test('message qui n\'est pas un objet', () {
      expect(
        () => decodeEnvelope('[1,2]'),
        throwsA(isA<ProtocolException>()),
      );
    });

    test('version inconnue refusée', () {
      expect(
        () => decodeEnvelope('{"v":99,"s":1,"t":"ping","d":{}}'),
        throwsA(isA<ProtocolException>()),
      );
    });

    test('numéro de séquence négatif refusé', () {
      expect(
        () => decodeEnvelope('{"v":1,"s":-1,"t":"ping","d":{}}'),
        throwsA(isA<ProtocolException>()),
      );
    });

    test('type inconnu refusé', () {
      expect(
        () => decodeEnvelope('{"v":1,"s":1,"t":"triche","d":{}}'),
        throwsA(isA<ProtocolException>()),
      );
    });

    test('coup sans carte refusé', () {
      expect(
        () => decodeEnvelope('{"v":1,"s":1,"t":"move","d":{}}'),
        throwsA(isA<ProtocolException>()),
      );
    });

    test('fin de manche sans gagnant refusée', () {
      expect(
        () => decodeEnvelope('{"v":1,"s":1,"t":"round_end","d":{}}'),
        throwsA(isA<ProtocolException>()),
      );
    });
  });

  group('remise en ordre des messages', () {
    Envelope env(int seq) => Envelope(seq: seq, body: const PingMessage());

    test('messages dans l\'ordre : livrés immédiatement', () {
      final reorderer = SequenceReorderer();

      expect(reorderer.accept(env(1)).map((e) => e.seq), [1]);
      expect(reorderer.accept(env(2)).map((e) => e.seq), [2]);
      expect(reorderer.nextExpected, 3);
    });

    test('message hors ordre : gardé jusqu\'au trou comblé', () {
      final reorderer = SequenceReorderer();

      expect(reorderer.accept(env(2)), isEmpty);
      expect(reorderer.accept(env(3)), isEmpty);
      final ready = reorderer.accept(env(1));

      expect(ready.map((e) => e.seq), [1, 2, 3]);
      expect(reorderer.nextExpected, 4);
    });

    test('doublon ignoré, en attente comme déjà livré', () {
      final reorderer = SequenceReorderer();

      expect(reorderer.accept(env(1)).length, 1);
      expect(reorderer.accept(env(1)), isEmpty);
      expect(reorderer.accept(env(3)), isEmpty);
      expect(reorderer.accept(env(3)), isEmpty);
      expect(reorderer.accept(env(2)).map((e) => e.seq), [2, 3]);
    });

    test('numérotation qui commence à une autre valeur', () {
      final reorderer = SequenceReorderer(firstSeq: 10);

      expect(reorderer.accept(env(9)), isEmpty);
      expect(reorderer.accept(env(10)).map((e) => e.seq), [10]);
    });
  });

  group('découpage en trames', () {
    test('chaque trame tient dans la taille BLE demandée', () {
      final frames = splitMessage(
        'a' * 200,
        messageId: 7,
        maxFrameBytes: 20,
      );

      expect(frames.length, greaterThan(1));
      for (final frame in frames) {
        expect(frame.toBytes().length, lessThanOrEqualTo(20));
        expect(frame.messageId, 7);
        expect(frame.total, frames.length);
      }
    });

    test('réassemblage fidèle, y compris accents et hors ordre', () {
      const text = '{"v":1,"s":5,"t":"move","d":{"card":"pique-dame"}} é à ç';
      final frames = splitMessage(text, messageId: 3, maxFrameBytes: 12);
      final reassembler = FrameReassembler();
      String? result;
      for (final frame in frames.reversed) {
        result = reassembler.add(Frame.fromBytes(frame.toBytes())) ?? result;
      }

      expect(result, text);
      expect(reassembler.pendingCount, 0);
    });

    test('message vide : une seule trame', () {
      final frames = splitMessage('', messageId: 0);

      expect(frames.length, 1);
      expect(FrameReassembler().add(frames.first), '');
    });

    test('trame reçue deux fois ignorée', () {
      final frames = splitMessage('bonjour', messageId: 1, maxFrameBytes: 5);
      final reassembler = FrameReassembler();

      expect(reassembler.add(frames[0]), isNull);
      expect(reassembler.add(frames[0]), isNull);
      expect(reassembler.pendingCount, 1);
    });

    test('trame tronquée refusée', () {
      expect(
        () => Frame.fromBytes(Uint8List.fromList([1, 0])),
        throwsA(isA<ProtocolException>()),
      );
    });

    test('index supérieur au total refusé', () {
      expect(
        () => Frame.fromBytes(Uint8List.fromList([1, 3, 2, 0])),
        throwsA(isA<ProtocolException>()),
      );
    });

    test('total incohérent entre deux trames refusé', () {
      final reassembler = FrameReassembler();
      reassembler.add(
        Frame(
          messageId: 9,
          index: 0,
          total: 2,
          payload: Uint8List(0),
        ),
      );

      expect(
        () => reassembler.add(
          Frame(
            messageId: 9,
            index: 1,
            total: 3,
            payload: Uint8List(0),
          ),
        ),
        throwsA(isA<ProtocolException>()),
      );
    });

    test('taille de trame trop petite refusée', () {
      expect(
        () => splitMessage('x', messageId: 1, maxFrameBytes: 3),
        throwsArgumentError,
      );
    });

    test('message trop long pour un seul message refusé', () {
      expect(
        () => splitMessage('x' * 1000, messageId: 1, maxFrameBytes: 4),
        throwsArgumentError,
      );
    });
  });

  test('un message complet traverse trames puis enveloppe', () {
    const original = Envelope(
      seq: 12,
      body: RoundEndMessage(winnerId: 'équipe-Nord'),
    );
    final frames = splitMessage(
      encodeEnvelope(original),
      messageId: 4,
      maxFrameBytes: 16,
    );
    final reassembler = FrameReassembler();
    String? full;
    for (final frame in frames) {
      full = reassembler.add(frame) ?? full;
    }
    final decoded = decodeEnvelope(full!);

    expect(decoded.seq, 12);
    expect(decoded.body.toJson(), {'winner': 'équipe-Nord'});
  });
}
