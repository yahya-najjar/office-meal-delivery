import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/ordering_provider.dart';
import '../../widgets/ssf_chrome.dart';
import '../../widgets/status_badges.dart';
import 'cart_sheet.dart';
import 'my_orders_screen.dart';
import 'shops_screen.dart';

class EmployeeShell extends StatefulWidget {
  const EmployeeShell({super.key});

  @override
  State<EmployeeShell> createState() => _EmployeeShellState();
}

class _EmployeeShellState extends State<EmployeeShell> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrderingProvider>().loadAll();
    });
  }

  void _openCart() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CartSheet(
        onOrderSubmitted: () {
          setState(() => _selectedIndex = 1);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final ordering = context.watch<OrderingProvider>();
    final cart = context.watch<CartProvider>();
    final s = context.tr;
    final user = auth.user!;
    final isWide = MediaQuery.of(context).size.width >= 900;
    final portalTitle =
        (auth.settings.appName == 'Office Meal Delivery' && s.isAr)
            ? s.defaultPortalName
            : auth.settings.appName;

    final body = Column(
      children: [
        _RoundBanner(ordering: ordering),
        Expanded(
          child: IndexedStack(
            index: _selectedIndex,
            children: [
              ShopsScreen(onOpenCart: _openCart),
              const MyOrdersScreen(),
            ],
          ),
        ),
      ],
    );

    final topBar = SsfTopBar(
      title: portalTitle,
      subtitle:
          '${user.fullName}${user.departmentName != null ? ' • ${user.departmentName}' : ''}',
      leadingIcon: Icons.restaurant_menu_rounded,
      actions: [
        InkWell(
          onTap: _openCart,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              gradient: cart.isEmpty ? null : AppTheme.goldGradient,
              color: cart.isEmpty ? Colors.white.withValues(alpha: 0.12) : null,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: cart.isEmpty
                    ? Colors.white.withValues(alpha: 0.2)
                    : AppTheme.goldPale,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Badge(
                  isLabelVisible: !cart.isEmpty,
                  backgroundColor: AppTheme.primaryDark,
                  textColor: AppTheme.goldPale,
                  label: Text('${cart.totalItemCount}'),
                  child: Icon(
                    Icons.shopping_bag_outlined,
                    size: 19,
                    color: cart.isEmpty
                        ? AppTheme.headerText
                        : AppTheme.primaryDark,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  cart.isEmpty
                      ? s.cart
                      : auth.settings.formatPrice(cart.totalAmount),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: cart.isEmpty
                        ? AppTheme.headerText
                        : AppTheme.primaryDark,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SsfLanguageToggle(darkBackground: true),
        SsfTopbarIconButton(
          icon: Icons.refresh_rounded,
          tooltip: s.refresh,
          onPressed: () => ordering.loadAll(),
        ),
        if (!isWide)
          SsfTopbarIconButton(
            icon: Icons.logout_rounded,
            tooltip: s.signOut,
            onPressed: () {
              cart.clear();
              auth.logout();
            },
          ),
      ],
    );

    return Scaffold(
      appBar: isWide ? null : topBar,
      body: isWide
          ? Row(
              children: [
                SsfSidebar(
                  brandTitle: portalTitle,
                  brandSubtitle: user.departmentName ?? s.roleEmployee,
                  brandIcon: Icons.restaurant_menu_rounded,
                  groupLabel: s.sectionWorkspace,
                  selectedIndex: _selectedIndex,
                  onSelect: (i) => setState(() => _selectedIndex = i),
                  onLogout: () {
                    cart.clear();
                    auth.logout();
                  },
                  items: [
                    SsfSidebarItem(
                      icon: Icons.storefront_outlined,
                      activeIcon: Icons.storefront_rounded,
                      label: s.navShops,
                    ),
                    SsfSidebarItem(
                      icon: Icons.receipt_long_outlined,
                      activeIcon: Icons.receipt_long_rounded,
                      label: s.navMyOrders,
                    ),
                  ],
                ),
                Expanded(
                  child: Column(
                    children: [
                      topBar,
                      Expanded(child: body),
                    ],
                  ),
                ),
              ],
            )
          : body,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.storefront_outlined),
                  selectedIcon: const Icon(Icons.storefront_rounded),
                  label: s.navShops,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.receipt_long_outlined),
                  selectedIcon: const Icon(Icons.receipt_long_rounded),
                  label: s.navMyOrders,
                ),
              ],
            ),
      floatingActionButton: (!cart.isEmpty && _selectedIndex == 0 && !isWide)
          ? FloatingActionButton.extended(
              onPressed: _openCart,
              backgroundColor: AppTheme.primary,
              foregroundColor: AppTheme.goldPale,
              icon: const Icon(Icons.shopping_cart_checkout_rounded),
              label: Text(
                '${s.itemsCount(cart.totalItemCount)} • ${auth.settings.formatPrice(cart.totalAmount)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
    );
  }
}

class _RoundBanner extends StatelessWidget {
  final OrderingProvider ordering;

  const _RoundBanner({required this.ordering});

  @override
  Widget build(BuildContext context) {
    final s = context.tr;
    final round = ordering.activeRound;
    final isOpen = round != null && round.isOpen;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: isOpen ? AppTheme.mintLight : AppTheme.surfaceAlt,
        border: const Border(bottom: BorderSide(color: AppTheme.border)),
      ),
      child: Row(
        children: [
          RoundStatusBadge(status: isOpen ? 'open' : 'closed'),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isOpen
                  ? '${round.title}${round.notes.isNotEmpty ? ' — ${round.notes}' : ''}'
                  : s.roundClosedBanner,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: isOpen ? AppTheme.primary : AppTheme.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
