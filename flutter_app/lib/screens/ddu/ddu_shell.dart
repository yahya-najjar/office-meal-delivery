import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/ddu_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/live_notification_banner.dart';
import '../../widgets/ssf_chrome.dart';
import '../../widgets/status_badges.dart';
import 'departments_tab.dart';
import 'items_summary_tab.dart';
import 'live_feed_tab.dart';

class DduShell extends StatefulWidget {
  final bool embeddedInAdmin;

  const DduShell({super.key, this.embeddedInAdmin = false});

  @override
  State<DduShell> createState() => _DduShellState();
}

class _DduShellState extends State<DduShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DduProvider>().loadDashboard();
      NotificationService.requestPermission();
    });
  }

  Future<void> _showOpenRoundDialog() async {
    final ddu = context.read<DduProvider>();
    final s = context.trRead;
    final today = DateFormat('MMM d', s.isAr ? 'ar' : 'en').format(DateTime.now());
    final titleCtrl = TextEditingController(
      text: '${s.presetBreakfast} - $today',
    );
    final notesCtrl = TextEditingController();
    final hasOpen = ddu.openRound != null;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.openNewRoundTitle),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasOpen)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.warningBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    s.autoCloseWarning(ddu.openRound!.title),
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: Text(s.presetBreakfast),
                    onPressed: () =>
                        titleCtrl.text = '${s.presetBreakfast} - $today',
                  ),
                  ActionChip(
                    label: Text(s.presetLunch),
                    onPressed: () =>
                        titleCtrl.text = '${s.presetLunch} - $today',
                  ),
                  ActionChip(
                    label: Text(s.presetCoffee),
                    onPressed: () =>
                        titleCtrl.text = '${s.presetCoffee} - $today',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: s.roundTitleField,
                  hintText: s.roundTitleHint,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                decoration: InputDecoration(
                  labelText: s.roundNotesField,
                  hintText: s.roundNotesHint,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(s.openRoundAction),
          ),
        ],
      ),
    );

    if (confirmed == true && titleCtrl.text.trim().isNotEmpty) {
      try {
        await ddu.openNewRound(
          title: titleCtrl.text,
          notes: notesCtrl.text,
          closeExisting: true,
        );
        if (mounted) {
          showAppToast(
            context,
            titleCtrl.text.trim(),
            backgroundColor: AppTheme.success,
          );
        }
      } catch (e) {
        if (mounted) {
          showAppToast(
            context,
            e.toString(),
            backgroundColor: AppTheme.danger,
          );
        }
      }
    }
  }

  Future<void> _showRoundsPicker() async {
    final ddu = context.read<DduProvider>();
    final settings = context.read<AuthProvider>().settings;
    final s = context.trRead;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.35,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) => SafeArea(
          top: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.orderingRounds,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showOpenRoundDialog();
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(s.newRound),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ddu.rounds.isEmpty
                    ? Center(child: Text(s.noRoundsYet))
                    : ListView.separated(
                        controller: scrollCtrl,
                        padding: const EdgeInsets.all(14),
                        itemCount: ddu.rounds.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          final r = ddu.rounds[index];
                          final selected = r.id == ddu.selectedRoundId;
                          return Card(
                            color: selected ? AppTheme.mintSoft : Colors.white,
                            child: ListTile(
                              onTap: () {
                                Navigator.pop(ctx);
                                ddu.selectRound(r.id);
                              },
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      r.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  RoundStatusBadge(status: r.status),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  '${formatOrderTime(r.openedAt, isArabic: s.isAr)} • ${r.orderCount} ${s.metricOrders} • ${s.paidLabel} ${settings.formatPrice(r.paidAmount)} / ${settings.formatPrice(r.totalAmount)}',
                                  style: const TextStyle(fontSize: 12.5),
                                ),
                              ),
                              trailing: selected
                                  ? const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppTheme.primary,
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _selectTab(int i) {
    final ddu = context.read<DduProvider>();
    setState(() => _selectedIndex = i);
    if (i == 2 && ddu.unreadCount > 0) {
      ddu.markAllNotificationsRead();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final ddu = context.watch<DduProvider>();
    final settings = auth.settings;
    final s = context.tr;
    final isWide = MediaQuery.of(context).size.width >= 900;
    final overview = ddu.overview;
    final round = overview?.round;

    final content = Column(
      children: [
        if (ddu.latestBanner != null)
          LiveNotificationBanner(
            notification: ddu.latestBanner!,
            onDismiss: ddu.dismissBanner,
            onView: () {
              ddu.dismissBanner();
              _selectTab(2);
            },
          ),
        _RoundControlHeader(
          round: round,
          totals: overview?.totals,
          settings: settings,
          onSelectRound: _showRoundsPicker,
          onNewRound: _showOpenRoundDialog,
          onChangeStatus: (status) async {
            if (round == null) return;
            try {
              await ddu.updateRoundStatus(round.id, status);
            } catch (e) {
              if (context.mounted) {
                showAppToast(
                  context,
                  e.toString(),
                  backgroundColor: AppTheme.danger,
                );
              }
            }
          },
        ),
        if (widget.embeddedInAdmin)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              color: AppTheme.surface2,
              border: Border(bottom: BorderSide(color: AppTheme.border)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _EmbeddedTabPill(
                    icon: Icons.checklist_rounded,
                    label: s.navByItems,
                    selected: _selectedIndex == 0,
                    onTap: () => _selectTab(0),
                  ),
                  const SizedBox(width: 8),
                  _EmbeddedTabPill(
                    icon: Icons.people_rounded,
                    label: s.navByPerson,
                    selected: _selectedIndex == 1,
                    onTap: () => _selectTab(1),
                  ),
                  const SizedBox(width: 8),
                  _EmbeddedTabPill(
                    icon: Icons.notifications_active_rounded,
                    label: s.navLiveFeed,
                    selected: _selectedIndex == 2,
                    badgeCount: ddu.unreadCount,
                    onTap: () => _selectTab(2),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: ddu.isLoading && overview == null
              ? const Center(child: CircularProgressIndicator())
              : overview == null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.delivery_dining_rounded,
                              size: 64,
                              color: AppTheme.textDim,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              s.noRoundsYet,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              s.noRoundsSub,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 18),
                            SsfGoldButton(
                              onPressed: _showOpenRoundDialog,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.play_arrow_rounded),
                                  const SizedBox(width: 6),
                                  Text(s.openFirstRound),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : IndexedStack(
                      index: _selectedIndex,
                      children: [
                        ItemsSummaryTab(overview: overview),
                        DepartmentsTab(overview: overview),
                        LiveFeedTab(overview: overview),
                      ],
                    ),
        ),
      ],
    );

    if (widget.embeddedInAdmin) {
      return content;
    }

    final topBar = SsfTopBar(
      title: s.dduTitle,
      subtitle: ddu.isSocketConnected ? s.liveActive : s.reconnecting,
      leadingIcon: Icons.delivery_dining_rounded,
      liveDot: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: ddu.isSocketConnected ? const Color(0xFF4ADE80) : AppTheme.warning,
          shape: BoxShape.circle,
        ),
      ),
      actions: [
        SsfTopbarIconButton(
          icon: Icons.notifications_outlined,
          tooltip: s.notifications,
          badgeCount: ddu.unreadCount,
          onPressed: () => _selectTab(2),
        ),
        const SsfLanguageToggle(darkBackground: true),
        SsfTopbarIconButton(
          icon: Icons.refresh_rounded,
          tooltip: s.refresh,
          onPressed: () => ddu.loadDashboard(keepSelected: true),
        ),
        if (!isWide)
          SsfTopbarIconButton(
            icon: Icons.logout_rounded,
            tooltip: s.signOut,
            onPressed: () => auth.logout(),
          ),
      ],
    );

    return Scaffold(
      appBar: isWide ? null : topBar,
      body: isWide
          ? Row(
              children: [
                SsfSidebar(
                  brandTitle: s.dduTitle,
                  brandSubtitle: auth.user?.fullName ?? '',
                  brandIcon: Icons.delivery_dining_rounded,
                  groupLabel: s.sectionOperations,
                  selectedIndex: _selectedIndex,
                  onSelect: _selectTab,
                  onLogout: () => auth.logout(),
                  items: [
                    SsfSidebarItem(
                      icon: Icons.checklist_rounded,
                      activeIcon: Icons.checklist_rtl_rounded,
                      label: s.navByItems,
                    ),
                    SsfSidebarItem(
                      icon: Icons.people_outline_rounded,
                      activeIcon: Icons.people_rounded,
                      label: s.navByPerson,
                    ),
                    SsfSidebarItem(
                      icon: Icons.notifications_none_rounded,
                      activeIcon: Icons.notifications_active_rounded,
                      label: s.navLiveFeed,
                      badgeCount: ddu.unreadCount,
                    ),
                  ],
                ),
                Expanded(
                  child: Column(
                    children: [
                      topBar,
                      Expanded(child: content),
                    ],
                  ),
                ),
              ],
            )
          : content,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _selectTab,
              destinations: _navDestinations(s, ddu.unreadCount),
            ),
    );
  }

  List<NavigationDestination> _navDestinations(AppStrings s, int unreadCount) {
    return [
      NavigationDestination(
        icon: const Icon(Icons.checklist_rounded),
        label: s.navByItems,
      ),
      NavigationDestination(
        icon: const Icon(Icons.people_outline_rounded),
        selectedIcon: const Icon(Icons.people_rounded),
        label: s.navByPerson,
      ),
      NavigationDestination(
        icon: Badge(
          isLabelVisible: unreadCount > 0,
          backgroundColor: AppTheme.danger,
          label: Text('$unreadCount'),
          child: const Icon(Icons.notifications_none_rounded),
        ),
        selectedIcon: const Icon(Icons.notifications_active_rounded),
        label: s.navLiveFeed,
      ),
    ];
  }
}

class _RoundControlHeader extends StatelessWidget {
  final OrderingRound? round;
  final RoundTotals? totals;
  final AppSettings settings;
  final VoidCallback onSelectRound;
  final VoidCallback onNewRound;
  final ValueChanged<String> onChangeStatus;

  const _RoundControlHeader({
    required this.round,
    required this.totals,
    required this.settings,
    required this.onSelectRound,
    required this.onNewRound,
    required this.onChangeStatus,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.tr;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
              InkWell(
                onTap: onSelectRound,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.surface2,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderStrong),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (round != null) ...[
                        RoundStatusBadge(status: round!.status),
                        const SizedBox(width: 10),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: Text(
                            round!.title,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                      ] else
                        Text(
                          s.noRoundSelected,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: AppTheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (round != null && round!.isOpen)
                    OutlinedButton.icon(
                      onPressed: () => onChangeStatus('closed'),
                      icon: const Icon(Icons.lock_outline_rounded, size: 17),
                      label: Text(s.closeOrdering),
                    ),
                  if (round != null && round!.isClosed) ...[
                    OutlinedButton.icon(
                      onPressed: () => onChangeStatus('open'),
                      icon: const Icon(Icons.lock_open_rounded, size: 17),
                      label: Text(s.reopen),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => onChangeStatus('completed'),
                      icon: const Icon(Icons.verified_outlined, size: 17),
                      label: Text(s.completeRound),
                    ),
                  ],
                  SsfGoldButton(
                    onPressed: onNewRound,
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_rounded, size: 18),
                        const SizedBox(width: 4),
                        Text(s.newRound, style: const TextStyle(fontSize: 13.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            ),
          ),
          if (totals != null) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _MetricChip(
                    label: s.metricTotalItems,
                    value: '${totals!.totalItems}',
                    icon: Icons.fastfood_outlined,
                    accent: AppTheme.primary,
                  ),
                  const SizedBox(width: 8),
                  _MetricChip(
                    label: s.metricOrders,
                    value: '${totals!.totalOrders}',
                    icon: Icons.receipt_long_outlined,
                    accent: AppTheme.goldDark,
                  ),
                  const SizedBox(width: 8),
                  _MetricChip(
                    label: s.metricPaidTotal,
                    value:
                        '${settings.formatPrice(totals!.paidAmount)} / ${settings.formatPrice(totals!.totalAmount)}',
                    icon: Icons.payments_outlined,
                    accent: totals!.unpaidAmount == 0 && totals!.totalAmount > 0
                        ? AppTheme.success
                        : AppTheme.warning,
                  ),
                  const SizedBox(width: 8),
                  _MetricChip(
                    label: s.metricDeptsPaid,
                    value:
                        '${totals!.fullPaidDepartments} / ${totals!.departmentCount}',
                    icon: Icons.apartment_rounded,
                    accent: totals!.notFullPaidDepartments == 0 &&
                            totals!.departmentCount > 0
                        ? AppTheme.success
                        : AppTheme.danger,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  const _MetricChip({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmbeddedTabPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  const _EmbeddedTabPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppTheme.primary : AppTheme.borderStrong,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Badge(
              isLabelVisible: badgeCount > 0,
              backgroundColor: AppTheme.danger,
              label: Text('$badgeCount'),
              child: Icon(
                icon,
                size: 18,
                color: selected ? AppTheme.goldPale : AppTheme.primary,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: AppTheme.fontFamily,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppTheme.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
