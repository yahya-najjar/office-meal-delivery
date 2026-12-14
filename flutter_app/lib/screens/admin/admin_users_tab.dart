import 'dart:math';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../widgets/ssf_chrome.dart';
import '../../widgets/status_badges.dart';

class AdminUsersTab extends StatefulWidget {
  const AdminUsersTab({super.key});

  @override
  State<AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends State<AdminUsersTab> {
  List<AppUser> _users = [];
  List<DepartmentModel> _departments = [];
  bool _loading = true;
  String _search = '';
  String _roleFilter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _generateStrongPassword({int length = 12}) {
    const upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    const lower = 'abcdefghijkmnopqrstuvwxyz';
    const digits = '23456789';
    const symbols = '@#%&*!';
    const all = '$upper$lower$digits$symbols';
    final rng = Random.secure();

    String pick(String pool) => pool[rng.nextInt(pool.length)];

    final chars = <String>[
      pick(upper),
      pick(upper),
      pick(lower),
      pick(lower),
      pick(digits),
      pick(digits),
      pick(symbols),
      pick(symbols),
    ];
    while (chars.length < length) {
      chars.add(pick(all));
    }
    for (int i = chars.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final tmp = chars[i];
      chars[i] = chars[j];
      chars[j] = tmp;
    }
    return chars.join();
  }

  Future<void> _copyToClipboard(String text) async {
    final s = context.trRead;
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.passwordCopied),
          backgroundColor: AppTheme.primary,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = context.read<ApiService>();
      final results = await Future.wait([
        api.get('/api/admin/users'),
        api.get('/api/admin/departments'),
      ]);
      final usersRaw = (results[0]['users'] as List<dynamic>?) ?? const [];
      final deptsRaw = (results[1]['departments'] as List<dynamic>?) ?? const [];
      setState(() {
        _users = usersRaw
            .map((e) => AppUser.fromJson(e as Map<String, dynamic>))
            .toList();
        _departments = deptsRaw
            .map((e) => DepartmentModel.fromJson(e as Map<String, dynamic>))
            .toList();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showUserDialog({AppUser? existing}) async {
    final s = context.trRead;
    final fullNameCtrl = TextEditingController(text: existing?.fullName ?? '');
    final usernameCtrl = TextEditingController(text: existing?.username ?? '');
    final passwordCtrl = TextEditingController();
    bool obscurePw = true;
    String role = existing?.role ?? 'employee';
    int? deptId = existing?.departmentId;
    bool isActive = existing?.isActive ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(existing == null ? s.createUser : s.editUser),
          content: SizedBox(
            width: 430,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: fullNameCtrl,
                    decoration: InputDecoration(
                      labelText: s.fullName,
                      hintText: s.fullNameHint,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: usernameCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: s.username,
                      hintText: s.usernameHint,
                    ),
                  ),
                  if (existing == null) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: passwordCtrl,
                      obscureText: obscurePw,
                      onChanged: (_) => setLocal(() {}),
                      decoration: InputDecoration(
                        labelText: s.initialPassword,
                        hintText: s.min4Chars,
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (passwordCtrl.text.isNotEmpty)
                              IconButton(
                                tooltip: s.copyPassword,
                                onPressed: () =>
                                    _copyToClipboard(passwordCtrl.text),
                                icon: const Icon(
                                  Icons.copy_rounded,
                                  size: 19,
                                  color: AppTheme.primary,
                                ),
                              ),
                            IconButton(
                              onPressed: () =>
                                  setLocal(() => obscurePw = !obscurePw),
                              icon: Icon(
                                obscurePw
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          final generated = _generateStrongPassword();
                          passwordCtrl.text = generated;
                          setLocal(() => obscurePw = false);
                        },
                        icon: const Icon(
                          Icons.auto_awesome_rounded,
                          size: 17,
                          color: AppTheme.goldDark,
                        ),
                        label: Text(s.generatePassword),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: role,
                    decoration: InputDecoration(labelText: s.roleLabel),
                    items: [
                      DropdownMenuItem(
                        value: 'employee',
                        child: Text(s.roleEmployeeDesc),
                      ),
                      DropdownMenuItem(
                        value: 'ddu',
                        child: Text(s.roleDduDesc),
                      ),
                      DropdownMenuItem(
                        value: 'admin',
                        child: Text(s.roleAdminDesc),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setLocal(() => role = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int?>(
                    initialValue: _departments.any((d) => d.id == deptId)
                        ? deptId
                        : null,
                    decoration: InputDecoration(labelText: s.departmentLabel),
                    items: [
                      DropdownMenuItem<int?>(
                        value: null,
                        child: Text(s.noDepartment),
                      ),
                      ..._departments.map(
                        (d) => DropdownMenuItem<int?>(
                          value: d.id,
                          child: Text(d.name),
                        ),
                      ),
                    ],
                    onChanged: (v) => setLocal(() => deptId = v),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.accountActive),
                    value: isActive,
                    onChanged: (v) => setLocal(() => isActive = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(existing == null ? s.createUser : s.save),
            ),
          ],
        ),
      ),
    );

    if (saved != true || !mounted) return;

    try {
      final api = context.read<ApiService>();
      final createdPassword = passwordCtrl.text;
      final createdUsername = usernameCtrl.text.trim();
      if (existing == null) {
        await api.post('/api/admin/users', {
          'fullName': fullNameCtrl.text.trim(),
          'username': createdUsername,
          'password': createdPassword,
          'role': role,
          'departmentId': deptId,
          'isActive': isActive,
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(s.userCreatedMsg(createdUsername)),
              backgroundColor: AppTheme.success,
              action: createdPassword.isNotEmpty
                  ? SnackBarAction(
                      label: s.copyPassword,
                      textColor: AppTheme.goldPale,
                      onPressed: () => _copyToClipboard(createdPassword),
                    )
                  : null,
            ),
          );
        }
      } else {
        await api.put('/api/admin/users/${existing.id}', {
          'fullName': fullNameCtrl.text.trim(),
          'username': createdUsername,
          'role': role,
          'departmentId': deptId,
          'isActive': isActive,
        });
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.danger),
        );
      }
    }
  }

  Future<void> _showSetPasswordDialog(AppUser user) async {
    final s = context.trRead;
    final pwCtrl = TextEditingController();
    bool obscurePw = true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(s.setPasswordTitle(user.fullName)),
          content: SizedBox(
            width: 390,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: pwCtrl,
                  obscureText: obscurePw,
                  autofocus: true,
                  onChanged: (_) => setLocal(() {}),
                  decoration: InputDecoration(
                    labelText: s.newPassword,
                    hintText: s.min4Chars,
                    prefixIcon: const Icon(Icons.key_rounded),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (pwCtrl.text.isNotEmpty)
                          IconButton(
                            tooltip: s.copyPassword,
                            onPressed: () => _copyToClipboard(pwCtrl.text),
                            icon: const Icon(
                              Icons.copy_rounded,
                              size: 19,
                              color: AppTheme.primary,
                            ),
                          ),
                        IconButton(
                          onPressed: () =>
                              setLocal(() => obscurePw = !obscurePw),
                          icon: Icon(
                            obscurePw
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      pwCtrl.text = _generateStrongPassword();
                      setLocal(() => obscurePw = false);
                    },
                    icon: const Icon(
                      Icons.auto_awesome_rounded,
                      size: 17,
                      color: AppTheme.goldDark,
                    ),
                    label: Text(s.generatePassword),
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
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(s.updatePassword),
            ),
          ],
        ),
      ),
    );
    if (saved != true || pwCtrl.text.isEmpty || !mounted) return;

    final updatedPw = pwCtrl.text;
    try {
      await context.read<ApiService>().patch(
        '/api/admin/users/${user.id}/password',
        {'password': updatedPw},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.passwordUpdatedMsg(user.username)),
            backgroundColor: AppTheme.success,
            action: SnackBarAction(
              label: s.copyPassword,
              textColor: AppTheme.goldPale,
              onPressed: () => _copyToClipboard(updatedPw),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.danger),
        );
      }
    }
  }

  Future<void> _deleteUser(AppUser user) async {
    final s = context.trRead;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteUser),
        content: Text(s.deleteUserConfirm(user.fullName, user.username)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.delete),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    try {
      await context.read<ApiService>().delete('/api/admin/users/${user.id}');
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.danger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.tr;
    final q = _search.trim().toLowerCase();
    final filtered = _users.where((u) {
      if (_roleFilter != 'all' && u.role != _roleFilter) return false;
      if (q.isEmpty) return true;
      return u.fullName.toLowerCase().contains(q) ||
          u.username.toLowerCase().contains(q) ||
          (u.departmentName ?? '').toLowerCase().contains(q);
    }).toList();

    return _loading
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${s.navUsers} (${filtered.length})',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                    SsfGoldButton(
                      onPressed: () => _showUserDialog(),
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.person_add_alt_1_rounded, size: 18),
                          const SizedBox(width: 6),
                          Text(s.addUser, style: const TextStyle(fontSize: 13.5)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (v) => setState(() => _search = v),
                  decoration: InputDecoration(
                    hintText: s.searchUsersHint,
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppTheme.primaryLight,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final entry in [
                      ('all', s.all),
                      ('employee', s.employeesFilter),
                      ('ddu', s.roleDdu),
                      ('admin', s.adminsFilter),
                    ])
                      ChoiceChip(
                        label: Text(entry.$2),
                        selected: _roleFilter == entry.$1,
                        onSelected: (_) => setState(() => _roleFilter = entry.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                ...filtered.map(
                  (u) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        u.fullName,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: u.isActive
                                              ? AppTheme.primary
                                              : AppTheme.textDim,
                                        ),
                                      ),
                                      RoleBadge(role: u.role),
                                      if (!u.isActive)
                                        StatusPill(
                                          label: s.inactive,
                                          fg: AppTheme.danger,
                                          bg: AppTheme.dangerBg,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '@${u.username}${u.departmentName != null ? ' • ${u.departmentName}' : ''}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: s.setPasswordTooltip,
                              onPressed: () => _showSetPasswordDialog(u),
                              icon: const Icon(
                                Icons.key_rounded,
                                color: AppTheme.goldDark,
                              ),
                            ),
                            IconButton(
                              tooltip: s.editUser,
                              onPressed: () => _showUserDialog(existing: u),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: s.deleteUser,
                              onPressed: () => _deleteUser(u),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppTheme.danger,
                              ),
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
