import 'dart:io';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'reminders_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  final AppState state;
  final void Function(int tabIndex) onNavigateTab;
  final VoidCallback onQuickAdd;

  const HomeScreen({
    super.key,
    required this.state,
    required this.onNavigateTab,
    required this.onQuickAdd,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayReminders = state.reminders
        .where((r) =>
            !r.isCompleted &&
            (r.isOverdue ||
                (r.remindAt.year == now.year &&
                    r.remindAt.month == now.month &&
                    r.remindAt.day == now.day)))
        .take(5)
        .toList();
    final upcomingCount = state.reminders.where((r) => !r.isCompleted).length;
    final openTickets = state.tickets
        .where((t) => t.status != TicketStatus.done && t.status != TicketStatus.cancelled)
        .toList();
    final urgentTickets = openTickets
        .where((t) => t.priority == TicketPriority.urgent || t.priority == TicketPriority.high)
        .take(4)
        .toList();
    final recentShots = state.attachments.take(8).toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final greeting = now.hour < 12
        ? 'صباح الخير'
        : now.hour < 17
            ? 'مساء الخير'
            : 'أهلاً بك';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset('assets/images/logo.png', width: 34, height: 34, fit: BoxFit.cover),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('فكرني', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, height: 1.1)),
                Text(
                  'Kabbani Furniture CRM',
                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.gold),
                ),
              ],
            ),
          ],
        ),
        actions: [
          ConnectionBadgeButton(
            state: state,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(state: state))),
          ),
          IconButton(
            tooltip: 'الإعدادات والربط بالـ CRM',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(state: state))),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => state.isCrmConnected ? state.syncWithCrm() : state.refreshAll(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            // Hero Banner
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.navy, AppColors.navyLight],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.navy.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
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
                              state.crmUsername.isNotEmpty ? '$greeting يا ${state.crmUsername}' : '$greeting!',
                              style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'كل مواعيدك وعملائك في مكان واحد',
                              style: TextStyle(color: Colors.white, fontSize: 17.5, fontWeight: FontWeight.w800),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.notifications_active_rounded, color: AppColors.goldLight, size: 26),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _HeroStatTile(
                          value: '$upcomingCount',
                          label: 'مواعيد قادمة',
                          icon: Icons.alarm_rounded,
                          onTap: () => onNavigateTab(1),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _HeroStatTile(
                          value: '${openTickets.length}',
                          label: 'صيانة مفتوحة',
                          icon: Icons.build_rounded,
                          onTap: () => onNavigateTab(3),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _HeroStatTile(
                          value: '${state.customers.length}',
                          label: 'عملاء',
                          icon: Icons.people_alt_rounded,
                          onTap: () => onNavigateTab(2),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Quick Action Chips
            Row(
              children: [
                Expanded(
                  child: _QuickActionBtn(
                    icon: Icons.add_alarm_rounded,
                    label: 'موعد جديد',
                    color: AppColors.gold,
                    onTap: () => showAddReminderSheet(context, state),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickActionBtn(
                    icon: Icons.add_a_photo_rounded,
                    label: 'سكرين شوت',
                    color: AppColors.sky,
                    onTap: () async {
                      final paths = await showPickImageSheet(context);
                      for (final p in paths) {
                        await state.addAttachment(
                          entityType: 'gallery',
                          entityId: 'general',
                          filePath: p,
                          caption: 'سكرين شوت ${formatArabicDate(DateTime.now())}',
                        );
                      }
                      if (paths.isNotEmpty && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('تم حفظ ${paths.length} صورة بنجاح في معرض فكرني')),
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickActionBtn(
                    icon: Icons.sync_rounded,
                    label: state.isSyncing ? 'جاري...' : 'مزامنة CRM',
                    color: AppColors.emerald,
                    onTap: () async {
                      final res = await state.syncWithCrm();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.message)));
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Today's Reminders
            SectionHeader(
              title: 'تذكيرات اليوم والمتأخرة',
              actionText: 'عرض الكل',
              onAction: () => onNavigateTab(1),
            ),
            if (todayReminders.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: AppColors.emeraldSoft,
                        child: Icon(Icons.check_circle_rounded, color: AppColors.emerald),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('لا توجد مواعيد متأخرة اليوم', style: TextStyle(fontWeight: FontWeight.w800)),
                            Text('أضف موعداً جديداً وسيفكرك التطبيق في وقته', style: TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => showAddReminderSheet(context, state),
                        icon: const Icon(Icons.add_circle_rounded, color: AppColors.gold),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...todayReminders.map((r) {
                final imgs = state.attachmentsFor('reminder', r.id);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => showReminderDetailSheet(context, state, r),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () => state.toggleReminderCompleted(r),
                              icon: Icon(
                                r.isCompleted ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                color: r.isOverdue ? AppColors.crimson : AppColors.gold,
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.schedule_rounded,
                                        size: 13,
                                        color: r.isOverdue ? AppColors.crimson : AppColors.textSecondaryLight,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        formatArabicDateTime(r.remindAt),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: r.isOverdue
                                              ? AppColors.crimson
                                              : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (r.linkedName.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      r.linkedName,
                                      style: const TextStyle(fontSize: 11.5, color: AppColors.gold, fontWeight: FontWeight.w700),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            if (imgs.isNotEmpty)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.file(
                                  File(imgs.first.filePath),
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),

            const SizedBox(height: 18),

            // Urgent Maintenance Requests
            if (urgentTickets.isNotEmpty) ...[
              SectionHeader(
                title: 'طلبات صيانة ذات أولوية',
                actionText: 'الصيانة',
                onAction: () => onNavigateTab(3),
              ),
              ...urgentTickets.map((t) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: (t.priority == TicketPriority.urgent ? AppColors.crimson : AppColors.amber)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.handyman_rounded,
                            color: t.priority == TicketPriority.urgent ? AppColors.crimson : AppColors.amber,
                          ),
                        ),
                        title: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                        subtitle: Text(
                          [if (t.customerName.isNotEmpty) t.customerName, if (t.invoiceNumber.isNotEmpty) t.invoiceNumber]
                              .join(' • '),
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: TicketStatusBadge(status: t.status),
                        onTap: () => onNavigateTab(3),
                      ),
                    ),
                  )),
              const SizedBox(height: 16),
            ],

            // Recent Screenshots
            if (recentShots.isNotEmpty) ...[
              SectionHeader(
                title: 'آخر السكرين شوت والصور',
                actionText: 'المعرض',
                onAction: () => onNavigateTab(4),
              ),
              SizedBox(
                height: 92,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: recentShots.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (ctx, i) {
                    final a = recentShots[i];
                    return GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FullScreenImageViewer(
                            imagePath: a.filePath,
                            caption: a.caption,
                            onDelete: () => state.deleteAttachment(a),
                          ),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(
                          File(a.filePath),
                          width: 92,
                          height: 92,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 92,
                            height: 92,
                            color: Colors.grey.shade300,
                            child: const Icon(Icons.broken_image_rounded),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],

            // CRM Setup Callout when not connected
            if (!state.isCrmConnected)
              Card(
                color: isDark ? AppColors.cardDarkElevated : AppColors.goldSoft,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.navy,
                    child: Icon(Icons.hub_rounded, color: AppColors.goldLight),
                  ),
                  title: const Text('اربط التطبيق مع Kabbani CRM', style: TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: const Text(
                    'زامن العملاء وطلبات الصيانة بحسابك الخاص واعمل أونلاين وأوفلاين بسهولة.',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(state: state))),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeroStatTile extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _HeroStatTile({
    required this.value,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: AppColors.goldLight),
                const Spacer(),
                Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              ],
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _QuickActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? AppColors.cardDark : AppColors.cardLight,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.14), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700), maxLines: 1),
            ],
          ),
        ),
      ),
    );
  }
}
