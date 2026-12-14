import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../widgets/ssf_chrome.dart';

class AdminDepartmentsTab extends StatefulWidget {
  const AdminDepartmentsTab({super.key});

  @override
  State<AdminDepartmentsTab> createState() => _AdminDepartmentsTabState();
}

class _AdminDepartmentsTabState extends State<AdminDepartmentsTab> {
  List<DepartmentModel> _departments = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await context.read<ApiService>().get('/api/admin/departments');
      final raw = (res['departments'] as List<dynamic>?) ?? const [];
      setState(() {
        _departments = raw
            .map((e) => DepartmentModel.fromJson(e as Map<String, dynamic>))
            .toList();
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showDepartmentDialog({DepartmentModel? existing}) async {
    final s = context.trRead;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? s.createDepartment : s.editDepartment),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: s.deptName,
                  hintText: s.deptNameHint,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: s.descriptionOpt,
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
            child: Text(existing == null ? s.create : s.save),
          ),
        ],
      ),
    );

    if (saved != true || nameCtrl.text.trim().isEmpty || !mounted) return;

    try {
      final api = context.read<ApiService>();
      final payload = {
        'name': nameCtrl.text.trim(),
        'description': descCtrl.text.trim(),
      };
      if (existing == null) {
        await api.post('/api/admin/departments', payload);
      } else {
        await api.put('/api/admin/departments/${existing.id}', payload);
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

  Future<void> _deleteDepartment(DepartmentModel dept) async {
    final s = context.trRead;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteDepartment),
        content: Text(s.deleteDeptConfirm(dept.name)),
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
      await context.read<ApiService>().delete('/api/admin/departments/${dept.id}');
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
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${s.navDepartments} (${_departments.length})',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                          SsfGoldButton(
                            onPressed: () => _showDepartmentDialog(),
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.add_rounded, size: 18),
                                const SizedBox(width: 4),
                                Text(s.addDepartment, style: const TextStyle(fontSize: 13.5)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ..._departments.map(
                        (dept) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            child: ListTile(
                              leading: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppTheme.mintLight,
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: const Icon(
                                  Icons.apartment_rounded,
                                  color: AppTheme.primary,
                                ),
                              ),
                              title: Text(
                                dept.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primary,
                                ),
                              ),
                              subtitle: Text(
                                '${s.usersCount(dept.userCount)}${dept.description.isNotEmpty ? ' • ${dept.description}' : ''}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: s.edit,
                                    onPressed: () =>
                                        _showDepartmentDialog(existing: dept),
                                    icon: const Icon(Icons.edit_outlined),
                                  ),
                                  IconButton(
                                    tooltip: s.delete,
                                    onPressed: () => _deleteDepartment(dept),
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
                ),
    );
  }
}
