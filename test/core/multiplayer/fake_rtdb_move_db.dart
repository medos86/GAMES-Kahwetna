import 'dart:async';

import 'package:kahwetne/core/multiplayer/rtdb_move_store.dart';

/// Faux accès RTDB : enregistre les écritures et pilote les flux à la main.
class FakeRtdbMoveDb implements RtdbMoveDb {
  final Map<String, Map<String, dynamic>> written = {};
  final Map<String, Map<String, dynamic>> updated = {};
  final List<String> removed = [];
  final StreamController<Map<Object?, Object?>?> childrenCtrl =
      StreamController.broadcast();
  final StreamController<Object?> valueCtrl = StreamController.broadcast();
  String? lastPath;
  String? lastStartAtKey;

  @override
  Future<void> set(String path, Map<String, dynamic> value) async {
    written[path] = value;
  }

  @override
  Future<void> update(String path, Map<String, dynamic> value) async {
    updated[path] = value;
  }

  @override
  Future<void> remove(String path) async {
    removed.add(path);
  }

  @override
  Stream<Map<Object?, Object?>?> watchChildren(
    String path, {
    String? startAtKey,
  }) {
    lastPath = path;
    lastStartAtKey = startAtKey;
    return childrenCtrl.stream;
  }

  @override
  Stream<Object?> watchValue(String path) {
    lastPath = path;
    return valueCtrl.stream;
  }
}
