import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/strings.dart';
import '../../core/update/update_links.dart';
import '../../core/update/update_policy.dart';
import '../../core/update/update_service.dart';

/// Vérification réelle : version installée + Remote Config, sans jamais bloquer en cas d'erreur.
Future<UpdateKind> defaultUpdateCheck() async {
  try {
    final info = await PackageInfo.fromPlatform();
    return await checkForUpdate(
      installedVersion: info.version,
      loadRemote: loadRemoteUpdateValues,
    );
  } catch (_) {
    return UpdateKind.none;
  }
}

/// Affiche [child], après avoir vérifié la version (issue #1856).
/// - Majeure plus récente : écran bloquant, seul bouton « Mettre à jour ».
/// - Mineure plus récente : dialogue fermable avec « Plus tard ».
class UpdateGate extends StatefulWidget {
  const UpdateGate({
    super.key,
    required this.child,
    this.check = defaultUpdateCheck,
  });

  final Widget child;
  final Future<UpdateKind> Function() check;

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> {
  bool _forced = false;

  @override
  void initState() {
    super.initState();
    unawaited(_verify());
  }

  Future<void> _verify() async {
    final kind = await widget.check();
    if (!mounted) return;
    if (kind == UpdateKind.forced) {
      setState(() => _forced = true);
    } else if (kind == UpdateKind.soft) {
      await _showSoftDialog();
    }
  }

  Future<void> _showSoftDialog() {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(Strings.updateTitleSoft),
        content: Text(Strings.updateBodySoft),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(Strings.updateLater),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              unawaited(openUpdateStore());
            },
            child: Text(Strings.updateButton),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_forced) return widget.child;
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    Strings.updateTitleForced,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(Strings.updateBodyForced, textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: openUpdateStore,
                    child: Text(Strings.updateButton),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
