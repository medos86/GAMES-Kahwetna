import 'package:material_ui/material_ui.dart';
import '../../../core/i18n/app_language.dart';

/// Barre du mode manuel : indique la sélection et la somme (#1180 : plus de bouton).
/// Clignote en rouge après une prise ratée.
class ChkobbaManualBar extends StatelessWidget {
  const ChkobbaManualBar({
    super.key,
    required this.feedback,
    required this.cardChosen,
    required this.sum,
    required this.pickCount,
    required this.flash,
  });

  final String? feedback;
  final bool cardChosen;
  final int sum;
  final int pickCount;
  final bool flash;

  @override
  Widget build(BuildContext context) {
    final String hint;
    if (feedback != null) {
      hint = feedback!;
    } else if (!cardChosen) {
      hint = t('chkManualHintChoose');
    } else if (pickCount == 0) {
      hint =
          t('chkManualHintPick');
    } else {
      hint = tf('chkManualHintSum', {'sum': '$sum'});
    }
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: flash ? const Color(0xCCDC2626) : const Color(0x00000000),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              hint,
              key: const ValueKey('chkobba-manual-hint'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
