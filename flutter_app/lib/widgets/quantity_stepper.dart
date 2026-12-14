import 'package:material_ui/material_ui.dart';
import '../config/app_theme.dart';
import '../l10n/app_localizations.dart';

class QuantityStepper extends StatelessWidget {
  final int count;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final bool enabled;

  const QuantityStepper({
    super.key,
    required this.count,
    required this.onIncrement,
    required this.onDecrement,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.tr;
    if (count <= 0) {
      return SizedBox(
        height: 36,
        child: FilledButton.icon(
          onPressed: enabled ? onIncrement : null,
          icon: const Icon(Icons.add_rounded, size: 18),
          label: Text(s.add),
          style: FilledButton.styleFrom(
            backgroundColor: AppTheme.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
            textStyle: const TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      );
    }

    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: AppTheme.mintSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove_rounded,
            tooltip: '-',
            onPressed: enabled ? onDecrement : null,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 32),
            child: Text(
              '$count',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: AppTheme.primary,
              ),
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            tooltip: '+',
            onPressed: enabled ? onIncrement : null,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 34,
      child: IconButton(
        padding: EdgeInsets.zero,
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, size: 18, color: AppTheme.primary),
      ),
    );
  }
}
