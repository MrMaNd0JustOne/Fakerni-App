import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../services/app_state.dart';
import '../services/crm_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class SettingsScreen extends StatefulWidget {
  final AppState state;
  const SettingsScreen({super.key, required this.state});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _urlCtrl;
  late TextEditingController _userCtrl;
  late TextEditingController _keyCtrl;
  bool _obscureKey = true;
  bool _connecting = false;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.state.crmUrl);
    _userCtrl = TextEditingController(text: widget.state.crmUsername);
    _keyCtrl = TextEditingController(text: widget.state.crmAccessKey);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _userCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    if (_userCtrl.text.trim().isEmpty || _keyCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل اسم المستخدم ومفتاح Access Key')),
      );
      return;
    }
    setState(() => _connecting = true);
    final res = await widget.state.connectCrm(
      url: _urlCtrl.text.trim(),
      username: _userCtrl.text.trim(),
      accessKey: _keyCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _connecting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? AppColors.emerald : AppColors.crimson,
      ),
    );
  }

  Future<void> _exportBackup() async {
    final jsonStr = await widget.state.db.exportBackupJson();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/fakerni_backup_${DateTime.now().millisecondsSinceEpoch}.json');
    await file.writeAsString(jsonStr);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'نسخة احتياطية من تطبيق فكرني',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (ctx, _) {
        final s = widget.state;
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Scaffold(
          appBar: AppBar(title: const Text('الإعدادات وربط الـ CRM')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
            children: [
              // Brand header card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.navy, AppColors.navyLight],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset('assets/images/logo.png', width: 54, height: 54, fit: BoxFit.cover),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('تطبيق فكرني', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                          Text(
                            s.isCrmConnected ? 'متصل بـ Kabbani CRM (${s.crmUsername})' : 'وضع العمل المحلي (Offline-First)',
                            style: TextStyle(
                              color: s.isCrmConnected ? AppColors.goldLight : Colors.white70,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // CRM Integration Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.hub_rounded, color: AppColors.gold),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text('ربط حساب Kabbani Furniture CRM', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: (s.isCrmConnected ? AppColors.emerald : AppColors.amber).withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              s.isCrmConnected ? 'متصل' : 'غير متصل',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: s.isCrmConnected ? AppColors.emerald : AppColors.amber,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _urlCtrl,
                        decoration: const InputDecoration(
                          labelText: 'رابط الـ CRM',
                          prefixIcon: Icon(Icons.link_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _userCtrl,
                        decoration: const InputDecoration(
                          labelText: 'اسم المستخدم (Username)',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _keyCtrl,
                        obscureText: _obscureKey,
                        decoration: InputDecoration(
                          labelText: 'مفتاح الـ API (Access Key)',
                          prefixIcon: const Icon(Icons.key_rounded),
                          suffixIcon: IconButton(
                            icon: Icon(_obscureKey ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            onPressed: () => setState(() => _obscureKey = !_obscureKey),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.cardDarkElevated : AppColors.goldSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'كيف تحصل على Access Key الخاص بك من الـ CRM؟\n'
                          '1) افتح Kabbani CRM وسجل دخولك.\n'
                          '2) اضغط على صورتك أعلى اليمين ← My Preferences.\n'
                          '3) انزل لقسم User Advanced Options وانسخ قيمة Access Key.',
                          style: TextStyle(fontSize: 12, height: 1.5),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: _connecting ? null : _connect,
                        icon: _connecting
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.login_rounded),
                        label: Text(_connecting ? 'جاري التحقق من الاتصال...' : (s.isCrmConnected ? 'تحديث الربط' : 'ربط الحساب الآن')),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.open_in_browser_rounded, size: 18),
                              label: const Text('فتح الـ CRM'),
                              onPressed: () => launchExternalUrl('${CrmService.defaultBaseUrl}/index.php'),
                            ),
                          ),
                          if (s.isCrmConnected) ...[
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.link_off_rounded, color: AppColors.crimson, size: 18),
                              label: const Text('فصل', style: TextStyle(color: AppColors.crimson)),
                              onPressed: () => s.disconnectCrm(),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Sync Center
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.sync_rounded, color: AppColors.emerald),
                          SizedBox(width: 8),
                          Text('مركز المزامنة (أونلاين / أوفلاين)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('حالة الإنترنت:', style: TextStyle(color: Theme.of(ctx).colorScheme.onSurface.withValues(alpha: 0.7))),
                          Text(
                            s.isOnline ? 'متصل بالإنترنت' : 'غير متصل (أوفلاين)',
                            style: TextStyle(fontWeight: FontWeight.w800, color: s.isOnline ? AppColors.emerald : AppColors.crimson),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('سجلات في انتظار الرفع:', style: TextStyle(color: Theme.of(ctx).colorScheme.onSurface.withValues(alpha: 0.7))),
                          Text('${s.pendingSyncCount}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.amber)),
                        ],
                      ),
                      if (s.lastSyncTime != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('آخر مزامنة:', style: TextStyle(color: Theme.of(ctx).colorScheme.onSurface.withValues(alpha: 0.7))),
                            Text(formatArabicDateTime(s.lastSyncTime!), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.emerald, foregroundColor: Colors.white),
                        onPressed: s.isSyncing
                            ? null
                            : () async {
                                final res = await s.syncWithCrm();
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(res.message)));
                                }
                              },
                        icon: s.isSyncing
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.sync_rounded),
                        label: Text(s.isSyncing ? 'جاري المزامنة...' : 'مزامنة الآن مع الـ CRM'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Preferences
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.dark_mode_outlined),
                      title: const Text('الوضع الليلي', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('مظهر مريح للعين في الإضاءة المنخفضة'),
                      value: s.isDarkMode,
                      onChanged: (v) => s.toggleDarkMode(v),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.notifications_active_outlined, color: AppColors.gold),
                      title: const Text('تجربة إشعار التذكير', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('تأكد أن تنبيهات فكرني تعمل على هاتفك'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => s.notifications.showTestNotification(),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.backup_outlined, color: AppColors.sky),
                      title: const Text('تصدير نسخة احتياطية (JSON)', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text('احفظ أو شارك نسخة من العملاء والصيانة والمفكرة'),
                      trailing: const Icon(Icons.share_outlined),
                      onTap: _exportBackup,
                    ),
                  ],
                ),
              ),

              if (s.syncLogs.isNotEmpty) ...[
                const SizedBox(height: 18),
                const SectionHeader(title: 'سجل آخر عمليات المزامنة'),
                ...s.syncLogs.take(6).map((log) {
                  final ok = log['status'] == 'success';
                  final err = log['status'] == 'error';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        dense: true,
                        leading: Icon(
                          ok ? Icons.check_circle_rounded : (err ? Icons.error_rounded : Icons.info_rounded),
                          color: ok ? AppColors.emerald : (err ? AppColors.crimson : AppColors.sky),
                        ),
                        title: Text('${log['action']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${log['message']}', style: const TextStyle(fontSize: 12)),
                      ),
                    ),
                  );
                }),
              ],

              const SizedBox(height: 20),
              const Center(
                child: Text(
                  'تطبيق فكرني • الإصدار 1.0.0\nمصمم خصيصاً لمتابعة عملاء وطلبات صيانة قباني للأثاث',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: AppColors.textSecondaryLight),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
