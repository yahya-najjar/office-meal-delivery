import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../config/app_theme.dart';
import '../l10n/app_localizations.dart';

String formatOrderTime(String raw, {bool isArabic = true}) {
  if (raw.isEmpty) return '';
  try {
    final normalized = raw.contains('T') ? raw : '${raw.replaceFirst(' ', 'T')}Z';
    final dt = DateTime.parse(normalized).toLocal();
    return DateFormat('yyyy/MM/dd • h:mm a', isArabic ? 'ar' : 'en').format(dt);
  } catch (_) {
    try {
      final normalized = raw.contains('T') ? raw : '${raw.replaceFirst(' ', 'T')}Z';
      final dt = DateTime.parse(normalized).toLocal();
      return DateFormat('MMM d, h:mm a').format(dt);
    } catch (_) {
      return raw;
    }
  }
}

class StatusPill extends StatelessWidget {
  final String label;
  final Color fg;
  final Color bg;
  final Color? borderColor;
  final IconData? icon;

  const StatusPill({
    super.key,
    required this.label,
    required this.fg,
    required this.bg,
    this.borderColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class DepartmentPaymentBadge extends StatelessWidget {
  final bool isFullPaid;
  final int? paidUsers;
  final int? totalUsers;

  const DepartmentPaymentBadge({
    super.key,
    required this.isFullPaid,
    this.paidUsers,
    this.totalUsers,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.tr;
    if (isFullPaid) {
      return StatusPill(
        label: s.fullPaid,
        fg: AppTheme.success,
        bg: AppTheme.successBg,
        borderColor: AppTheme.success.withValues(alpha: 0.25),
        icon: Icons.check_circle_rounded,
      );
    }
    final detail = (paidUsers != null && totalUsers != null)
        ? s.notFullPaidDetail(paidUsers!, totalUsers!)
        : s.notFullPaid;
    final zeroPaid = paidUsers == 0;
    return StatusPill(
      label: detail,
      fg: zeroPaid ? AppTheme.danger : AppTheme.warning,
      bg: zeroPaid ? AppTheme.dangerBg : AppTheme.warningBg,
      borderColor: (zeroPaid ? AppTheme.danger : AppTheme.warning)
          .withValues(alpha: 0.28),
      icon: Icons.pending_rounded,
    );
  }
}

class UserPaymentBadge extends StatelessWidget {
  final bool isPaid;

  const UserPaymentBadge({super.key, required this.isPaid});

  @override
  Widget build(BuildContext context) {
    final s = context.tr;
    return isPaid
        ? StatusPill(
            label: s.paid,
            fg: AppTheme.success,
            bg: AppTheme.successBg,
            borderColor: AppTheme.success.withValues(alpha: 0.25),
            icon: Icons.check_circle_rounded,
          )
        : StatusPill(
            label: s.unpaid,
            fg: AppTheme.danger,
            bg: AppTheme.dangerBg,
            borderColor: AppTheme.danger.withValues(alpha: 0.25),
            icon: Icons.schedule_rounded,
          );
  }
}

class RoundStatusBadge extends StatelessWidget {
  final String status;

  const RoundStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final s = context.tr;
    switch (status) {
      case 'open':
        return StatusPill(
          label: s.statusOpen,
          fg: AppTheme.success,
          bg: AppTheme.successBg,
          borderColor: AppTheme.success.withValues(alpha: 0.3),
          icon: Icons.radio_button_checked_rounded,
        );
      case 'completed':
        return StatusPill(
          label: s.statusCompleted,
          fg: AppTheme.info,
          bg: AppTheme.infoBg,
          borderColor: AppTheme.info.withValues(alpha: 0.3),
          icon: Icons.verified_rounded,
        );
      default:
        return StatusPill(
          label: s.statusClosed,
          fg: AppTheme.textSecondary,
          bg: AppTheme.surfaceAlt,
          borderColor: AppTheme.borderStrong,
          icon: Icons.lock_rounded,
        );
    }
  }
}

class RoleBadge extends StatelessWidget {
  final String role;

  const RoleBadge({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    final s = context.tr;
    switch (role) {
      case 'admin':
        return StatusPill(
          label: s.roleAdmin,
          fg: AppTheme.goldDark,
          bg: AppTheme.goldSoft,
          borderColor: AppTheme.gold.withValues(alpha: 0.45),
          icon: Icons.admin_panel_settings_rounded,
        );
      case 'ddu':
        return StatusPill(
          label: s.roleDdu,
          fg: AppTheme.primary,
          bg: AppTheme.mintLight,
          borderColor: AppTheme.primary.withValues(alpha: 0.25),
          icon: Icons.delivery_dining_rounded,
        );
      default:
        return StatusPill(
          label: s.roleEmployee,
          fg: AppTheme.info,
          bg: AppTheme.infoBg,
          borderColor: AppTheme.info.withValues(alpha: 0.25),
          icon: Icons.person_rounded,
        );
    }
  }
}
