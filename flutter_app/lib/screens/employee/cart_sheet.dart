import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/ordering_provider.dart';
import '../../widgets/quantity_stepper.dart';
import '../../widgets/ssf_chrome.dart';

class CartSheet extends StatefulWidget {
  final VoidCallback? onOrderSubmitted;

  const CartSheet({super.key, this.onOrderSubmitted});

  @override
  State<CartSheet> createState() => _CartSheetState();
}

class _CartSheetState extends State<CartSheet> {
  final _notesCtrl = TextEditingController();
  String? _submitError;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitOrder() async {
    final cart = context.read<CartProvider>();
    final ordering = context.read<OrderingProvider>();
    final s = context.trRead;
    setState(() => _submitError = null);

    try {
      await ordering.submitOrder(
        items: cart.toOrderItemsPayload(),
        notes: _notesCtrl.text,
      );
      cart.clear();
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppToast(
        context,
        s.orderSubmittedMsg,
        backgroundColor: AppTheme.success,
      );
      widget.onOrderSubmitted?.call();
    } catch (e) {
      if (mounted) {
        setState(() => _submitError = e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final ordering = context.watch<OrderingProvider>();
    final settings = context.watch<AuthProvider>().settings;
    final s = context.tr;
    final canOrder = ordering.activeRound?.isOpen ?? false;
    final byShop = cart.entriesByShop;

    final mq = MediaQuery.of(context);
    final keyboardInset = mq.viewInsets.bottom;
    final bottomSafe =
        mq.padding.bottom > 0 ? mq.padding.bottom : mq.viewPadding.bottom;
    final availableHeight =
        (mq.size.height - keyboardInset).clamp(260.0, mq.size.height);

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: availableHeight * 0.88,
        ),
        decoration: const BoxDecoration(
          color: AppTheme.surfaceBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
            decoration: const BoxDecoration(
              gradient: AppTheme.topbarGradient,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.gold.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.shopping_bag_rounded,
                      color: AppTheme.goldPale,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.yourOrderCart,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            ordering.activeRound != null
                                ? '${s.roundLabel} ${ordering.activeRound!.title}'
                                : s.noOpenRound,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.headerText.withValues(alpha: 0.78),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!cart.isEmpty)
                      TextButton(
                        onPressed: () => cart.clear(),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.red.shade200,
                        ),
                        child: Text(s.clear),
                      ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppTheme.headerText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SsfGoldSeam(),

          if (cart.isEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(24, 64, 24, 64 + bottomSafe),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.shopping_bag_outlined,
                    size: 56,
                    color: AppTheme.textDim,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.cartEmptyTitle,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.cartEmptySubtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.textSecondary),
                  ),
                ],
              ),
            )
          else ...[
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(16),
                children: [
                  ...byShop.entries.map((shopGroup) {
                    final shopSubtotal = shopGroup.value
                        .fold<double>(0, (sum, e) => sum + e.lineTotal);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.storefront_rounded,
                                        size: 18,
                                        color: AppTheme.primary,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        shopGroup.key,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.5,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    settings.formatPrice(shopSubtotal),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.goldDark,
                                    ),
                                  ),
                                ],
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: Divider(height: 1),
                              ),
                              ...shopGroup.value.map((entry) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              entry.customPrice != null
                                                  ? '${entry.item.name} (${settings.formatPrice(entry.effectiveUnitPrice)})'
                                                  : entry.item.name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14.5,
                                              ),
                                            ),
                                            Text(
                                              '${settings.formatPrice(entry.effectiveUnitPrice)} ${s.eachLabel} • ${settings.formatPrice(entry.lineTotal)}',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppTheme.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      QuantityStepper(
                                        count: entry.quantity,
                                        onIncrement: () =>
                                            cart.incrementByKey(entry.cartKey),
                                        onDecrement: () =>
                                            cart.decrementByKey(entry.cartKey),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: s.orderNotesLabel,
                      hintText: s.orderNotesHint,
                      prefixIcon: const Icon(Icons.edit_note_rounded),
                    ),
                  ),
                  if (_submitError != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.dangerBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _submitError!,
                        style: const TextStyle(
                          color: AppTheme.danger,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            Container(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + (keyboardInset > 0 ? 0 : bottomSafe),
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppTheme.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${s.total} (${s.itemsCount(cart.totalItemCount)})',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      Text(
                        settings.formatPrice(cart.totalAmount),
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SsfGoldButton(
                    onPressed:
                        (!canOrder || ordering.isSubmitting) ? null : _submitOrder,
                    height: 50,
                    fullWidth: true,
                    child: ordering.isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppTheme.primaryDark,
                            ),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.send_rounded, size: 19),
                              const SizedBox(width: 8),
                              Text(canOrder ? s.submitOrderBtn : s.roundClosedBtn),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      ),
    );
  }
}
