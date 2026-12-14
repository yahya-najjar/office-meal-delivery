import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../widgets/ssf_chrome.dart';

class CustomPriceResult {
  final double customPrice;
  final int quantity;

  const CustomPriceResult({
    required this.customPrice,
    required this.quantity,
  });
}

Future<CustomPriceResult?> showCustomPriceDialog(
  BuildContext context, {
  required MealItem item,
  required String shopName,
}) {
  final s = context.trRead;
  final currency = context.read<AuthProvider>().settings.currency.trim();
  final amountCtrl = TextEditingController();
  int qty = 1;
  String? errorText;

  return showDialog<CustomPriceResult>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) {
        void submit() {
          final parsed = double.tryParse(amountCtrl.text.trim());
          if (parsed == null || parsed <= 0) {
            setLocal(() => errorText = s.enterValidAmount);
            return;
          }
          Navigator.pop(
            ctx,
            CustomPriceResult(customPrice: parsed, quantity: qty),
          );
        }

        return AlertDialog(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                item.name,
                style: const TextStyle(
                  color: AppTheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                shopName,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 390,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.customPricePrompt,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final preset in const [25, 50, 75, 100, 150, 200])
                      ActionChip(
                        label: Text('$preset $currency'),
                        onPressed: () {
                          amountCtrl.text = '$preset';
                          setLocal(() => errorText = null);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: amountCtrl,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onSubmitted: (_) => submit(),
                  onChanged: (_) {
                    if (errorText != null) setLocal(() => errorText = null);
                  },
                  decoration: InputDecoration(
                    labelText: s.customAmountField,
                    hintText: '50',
                    suffixText: currency,
                    errorText: errorText,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      s.quantityLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.mintSoft,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppTheme.primary.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed:
                                qty > 1 ? () => setLocal(() => qty--) : null,
                            icon: const Icon(Icons.remove_rounded, size: 18),
                          ),
                          SizedBox(
                            width: 28,
                            child: Text(
                              '$qty',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => setLocal(() => qty++),
                            icon: const Icon(Icons.add_rounded, size: 18),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.cancel),
            ),
            SsfGoldButton(
              onPressed: submit,
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Text(s.addToCart),
            ),
          ],
        );
      },
    ),
  );
}
