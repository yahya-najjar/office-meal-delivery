import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/ddu_provider.dart';
import '../../widgets/status_badges.dart';
import 'department_detail_screen.dart';

class DepartmentsTab extends StatefulWidget {
  final DduRoundOverview overview;

  const DepartmentsTab({super.key, required this.overview});

  @override
  State<DepartmentsTab> createState() => _DepartmentsTabState();
}

class _DepartmentsTabState extends State<DepartmentsTab> {
  String? _selectedDeptName;

  @override
  Widget build(BuildContext context) {
    final ddu = context.read<DduProvider>();
    final settings = context.watch<AuthProvider>().settings;
    final s = context.tr;
    final departments = widget.overview.departments;

    if (departments.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => ddu.refreshSelectedRound(),
        child: ListView(
          children: [
            const SizedBox(height: 110),
            const Icon(
              Icons.apartment_outlined,
              size: 56,
              color: AppTheme.textDim,
            ),
            const SizedBox(height: 12),
            Text(
              s.noDeptOrdersYet,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                s.noDeptOrdersSub,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textSecondary),
              ),
            ),
          ],
        ),
      );
    }

    final isWide = MediaQuery.of(context).size.width >= 960;

    DepartmentOrderSummary? selectedDept;
    if (isWide) {
      selectedDept = departments.firstWhere(
        (d) => d.departmentName == _selectedDeptName,
        orElse: () => departments.first,
      );
    }

    final listWidget = RefreshIndicator(
      onRefresh: () => ddu.refreshSelectedRound(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: departments.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final dept = departments[index];
          final progress =
              dept.totalUsers > 0 ? dept.paidUsers / dept.totalUsers : 0.0;
          final isSelected =
              isWide && selectedDept?.departmentName == dept.departmentName;

          return Card(
            color: isSelected ? AppTheme.mintSoft : Colors.white,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                if (isWide) {
                  setState(() => _selectedDeptName = dept.departmentName);
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DepartmentDetailScreen(
                        departmentName: dept.departmentName,
                      ),
                    ),
                  );
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: dept.isFullPaid
                                ? AppTheme.successBg
                                : AppTheme.warningBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.apartment_rounded,
                            color: dept.isFullPaid
                                ? AppTheme.success
                                : AppTheme.warning,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dept.departmentName,
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.usersOrdersLine(dept.totalUsers, dept.totalOrders),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        DepartmentPaymentBadge(
                          isFullPaid: dept.isFullPaid,
                          paidUsers: dept.paidUsers,
                          totalUsers: dept.totalUsers,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 7,
                        backgroundColor: AppTheme.surfaceAlt,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          dept.isFullPaid ? AppTheme.success : AppTheme.gold500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${s.paidLabel} ${settings.formatPrice(dept.paidAmount)} / ${settings.formatPrice(dept.totalAmount)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primary,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              dept.unpaidAmount > 0
                                  ? '${s.dueLabel} ${settings.formatPrice(dept.unpaidAmount)}'
                                  : s.allSettled,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: dept.unpaidAmount > 0
                                    ? AppTheme.danger
                                    : AppTheme.success,
                              ),
                            ),
                            if (!isWide) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 20,
                                color: AppTheme.textDim,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (!isWide) return listWidget;

    return Row(
      children: [
        SizedBox(width: 420, child: listWidget),
        const VerticalDivider(width: 1),
        Expanded(
          child: selectedDept == null
              ? Center(child: Text(s.selectDepartment))
              : DepartmentDetailBody(department: selectedDept),
        ),
      ],
    );
  }
}
