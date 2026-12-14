import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/ddu_provider.dart';
import '../../widgets/status_badges.dart';

class LiveFeedTab extends StatelessWidget {
  final DduRoundOverview overview;

  const LiveFeedTab({super.key, required this.overview});

  @override
  Widget build(BuildContext context) {
    final ddu = context.watch<DduProvider>();
    final settings = context.watch<AuthProvider>().settings;
    final s = context.tr;

    return RefreshIndicator(
      onRefresh: () async {
        await ddu.refreshSelectedRound();
        await ddu.refreshNotifications();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                s.realtimeNotifications,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                ),
              ),
              if (ddu.notifications.isNotEmpty)
                TextButton(
                  onPressed: () => ddu.markAllNotificationsRead(),
                  child: Text(s.markAllRead),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (ddu.notifications.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  s.noNotificationsYet,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
              ),
            )
          else
            ...ddu.notifications.take(15).map(
                  (n) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      color: n.isRead ? Colors.white : AppTheme.mintSoft,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: n.isRead
                              ? AppTheme.surfaceAlt
                              : AppTheme.primary,
                          foregroundColor: n.isRead
                              ? AppTheme.textSecondary
                              : AppTheme.goldPale,
                          child: const Icon(
                            Icons.notifications_active_rounded,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          n.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 2),
                            Text(n.body, style: const TextStyle(fontSize: 13)),
                            const SizedBox(height: 2),
                            Text(
                              formatOrderTime(n.createdAt, isArabic: s.isAr),
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.textDim,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
          const SizedBox(height: 18),
          Text(
            s.allOrdersInRound(overview.round.title, overview.orders.length),
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          if (overview.orders.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  s.noOrdersInRound,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
              ),
            )
          else
            ...overview.orders.map(
              (order) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${order.userName} (${order.departmentName})',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                  Text(
                                    '${s.orderNumber(order.id)} • ${formatOrderTime(order.createdAt, isArabic: s.isAr)}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            UserPaymentBadge(isPaid: order.isPaid),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: order.items
                              .map(
                                (item) => Chip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(
                                    '${item.quantity}× ${item.itemName}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${s.total}: ${settings.formatPrice(order.totalAmount)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                                color: AppTheme.primary,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => ddu.setOrderPayment(
                                orderId: order.id,
                                isPaid: !order.isPaid,
                              ),
                              icon: Icon(
                                order.isPaid
                                    ? Icons.undo_rounded
                                    : Icons.check_circle_outline_rounded,
                                size: 17,
                              ),
                              label: Text(
                                order.isPaid ? s.markUnpaid : s.markPaid,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
