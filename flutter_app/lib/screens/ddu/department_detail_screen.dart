import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/ddu_provider.dart';
import '../../widgets/status_badges.dart';

class DepartmentDetailScreen extends StatelessWidget {
  final String departmentName;

  const DepartmentDetailScreen({super.key, required this.departmentName});

  @override
  Widget build(BuildContext context) {
    final ddu = context.watch<DduProvider>();
    final s = context.tr;
    final overview = ddu.overview;
    final dept = overview?.departments.cast<DepartmentOrderSummary?>().firstWhere(
          (d) => d?.departmentName == departmentName,
          orElse: () => null,
        );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.g900,
        foregroundColor: AppTheme.headerText,
        title: Text(departmentName),
      ),
      body: dept == null
          ? Center(child: Text(s.deptOrdersNotFound))
          : DepartmentDetailBody(department: dept),
    );
  }
}

class DepartmentDetailBody extends StatelessWidget {
  final DepartmentOrderSummary department;

  const DepartmentDetailBody({super.key, required this.department});

  @override
  Widget build(BuildContext context) {
    final ddu = context.read<DduProvider>();
    final settings = context.watch<AuthProvider>().settings;
    final s = context.tr;

    final sortedUsers = [...department.users]..sort((a, b) {
        if (a.isPaid != b.isPaid) return a.isPaid ? 1 : -1;
        return a.fullName.compareTo(b.fullName);
      });

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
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
                            department.departmentName,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.paidUnpaidSummary(
                              department.paidUsers,
                              department.unpaidUsers,
                            ),
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    DepartmentPaymentBadge(
                      isFullPaid: department.isFullPaid,
                      paidUsers: department.paidUsers,
                      totalUsers: department.totalUsers,
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${s.collectedLabel} ${settings.formatPrice(department.paidAmount)} / ${settings.formatPrice(department.totalAmount)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: AppTheme.primary,
                          ),
                        ),
                        if (department.unpaidAmount > 0)
                          Text(
                            '${s.remainingLabel} ${settings.formatPrice(department.unpaidAmount)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppTheme.danger,
                            ),
                          ),
                      ],
                    ),
                    if (!department.isFullPaid)
                      FilledButton.icon(
                        onPressed: () => ddu.setDepartmentPayment(
                          departmentId: department.departmentId,
                          departmentName: department.departmentName,
                          isPaid: true,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.success,
                        ),
                        icon: const Icon(Icons.done_all_rounded, size: 18),
                        label: Text(s.markWholeDeptPaid),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: () => ddu.setDepartmentPayment(
                          departmentId: department.departmentId,
                          departmentName: department.departmentName,
                          isPaid: false,
                        ),
                        icon: const Icon(Icons.undo_rounded, size: 18),
                        label: Text(s.resetDeptUnpaid),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        Text(
          s.usersPaymentStatus,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.primary,
          ),
        ),
        const SizedBox(height: 10),

        ...sortedUsers.map(
          (user) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: user.isPaid
                              ? AppTheme.successBg
                              : AppTheme.dangerBg,
                          foregroundColor:
                              user.isPaid ? AppTheme.success : AppTheme.danger,
                          child: Text(
                            user.fullName.isNotEmpty
                                ? user.fullName[0].toUpperCase()
                                : '?',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.fullName,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '@${user.username} • ${s.total} ${settings.formatPrice(user.totalAmount)}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppTheme.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        UserPaymentBadge(isPaid: user.isPaid),
                      ],
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Divider(height: 1),
                    ),
                    ...user.orders.map(
                      (order) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...order.items.map(
                            (line) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.mintLight,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '${line.quantity}×',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                        color: AppTheme.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${line.itemName}  (${line.shopName})',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    settings.formatPrice(line.lineTotal),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (order.notes.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(
                                '${s.notePrefix} ${order.notes}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (user.isPaid)
                          OutlinedButton.icon(
                            onPressed: () => ddu.setUserPayment(
                              userId: user.userId,
                              isPaid: false,
                            ),
                            icon: const Icon(Icons.close_rounded, size: 17),
                            label: Text(s.markUnpaid),
                          )
                        else
                          FilledButton.icon(
                            onPressed: () => ddu.setUserPayment(
                              userId: user.userId,
                              isPaid: true,
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.success,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                            ),
                            icon: const Icon(Icons.check_rounded, size: 18),
                            label: Text(
                              '${s.markPaid} (${settings.formatPrice(user.unpaidAmount)})',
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
    );
  }
}
