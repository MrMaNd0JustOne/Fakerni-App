import 'dart:io';
import 'package:flutter/material.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'customers_screen.dart';
import 'home_screen.dart';
import 'maintenance_screen.dart';
import 'notebook_screen.dart';
import 'reminders_screen.dart';

class MainShell extends StatefulWidget {
  final AppState state;
  const MainShell({super.key, required this.state});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _setupShareReceiver());
  }

  Future<void> _setupShareReceiver() async {
    final initial = await widget.state.media.getInitialShare();
    if (initial != null && mounted) {
      _handleIncomingShare(initial);
    }
    widget.state.media.listenForIncomingShares((payload) {
      if (mounted) _handleIncomingShare(payload);
    });
  }

  Future<void> _handleIncomingShare(Map<String, String> payload) async {
    final type = payload['type'];
    if (type == 'image' && payload['path'] != null) {
      final savedPath = await widget.state.media.copyToPermanentStorage(payload['path']!);
      if (savedPath == null || !mounted) return;
      _showSharedImageActionSheet(savedPath);
    } else if (type == 'text' && payload['text'] != null) {
      final text = payload['text']!;
      if (!mounted) return;
      showAddNoteSheet(context, widget.state, initialContent: text);
    }
  }

  Future<void> _showSharedImageActionSheet(String imagePath) async {
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(File(imagePath), width: 58, height: 58, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('تم استلام سكرين شوت!', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        Text('أين تريد حفظ هذه الصورة في فكرني؟', style: TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.goldSoft,
                  child: Icon(Icons.add_alarm_rounded, color: AppColors.gold),
                ),
                title: const Text('إضافة موعد / تذكير بهذه الصورة', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  showAddReminderSheet(context, widget.state, initialImagePaths: [imagePath]);
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.violetSoft,
                  child: Icon(Icons.handyman_rounded, color: AppColors.violet),
                ),
                title: const Text('إنشاء طلب صيانة بالصورة', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  showAddTicketSheet(context, widget.state, initialImagePaths: [imagePath]);
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.emeraldSoft,
                  child: Icon(Icons.person_add_alt_1_rounded, color: AppColors.emerald),
                ),
                title: const Text('إضافة عميل جديد بالصورة', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  showAddCustomerSheet(context, widget.state, initialImagePaths: [imagePath]);
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.skySoft,
                  child: Icon(Icons.photo_library_rounded, color: AppColors.sky),
                ),
                title: const Text('حفظ سريع في معرض السكرين شوت', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () async {
                  Navigator.pop(ctx);
                  await widget.state.addAttachment(
                    entityType: 'gallery',
                    entityId: 'general',
                    filePath: imagePath,
                    caption: 'سكرين شوت مستلم ${formatArabicDate(DateTime.now())}',
                  );
                  if (mounted) {
                    setState(() => _currentIndex = 4);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم حفظ الصورة في معرض فكرني')),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openQuickAdd() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('إضافة سريعة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.add_alarm_rounded, color: AppColors.gold),
                title: const Text('موعد / تذكير جديد', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  showAddReminderSheet(context, widget.state);
                },
              ),
              ListTile(
                leading: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.emerald),
                title: const Text('عميل جديد', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  showAddCustomerSheet(context, widget.state);
                },
              ),
              ListTile(
                leading: const Icon(Icons.handyman_rounded, color: AppColors.violet),
                title: const Text('طلب صيانة جديد', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  showAddTicketSheet(context, widget.state);
                },
              ),
              ListTile(
                leading: const Icon(Icons.note_add_rounded, color: AppColors.sky),
                title: const Text('ملاحظة في المفكرة', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () {
                  Navigator.pop(ctx);
                  showAddNoteSheet(context, widget.state);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        state: widget.state,
        onNavigateTab: (idx) => setState(() => _currentIndex = idx),
        onQuickAdd: _openQuickAdd,
      ),
      RemindersScreen(state: widget.state),
      CustomersScreen(state: widget.state),
      MaintenanceScreen(state: widget.state),
      NotebookScreen(state: widget.state),
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pendingReminders = widget.state.reminders.where((r) => !r.isCompleted).length;

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
        indicatorColor: AppColors.gold.withValues(alpha: 0.2),
        elevation: 6,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: AppColors.gold),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: pendingReminders > 0,
              label: Text('$pendingReminders'),
              backgroundColor: AppColors.gold,
              child: const Icon(Icons.alarm_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: pendingReminders > 0,
              label: Text('$pendingReminders'),
              backgroundColor: AppColors.gold,
              child: const Icon(Icons.alarm_rounded, color: AppColors.gold),
            ),
            label: 'المواعيد',
          ),
          const NavigationDestination(
            icon: Icon(Icons.people_outline_rounded),
            selectedIcon: Icon(Icons.people_rounded, color: AppColors.gold),
            label: 'العملاء',
          ),
          const NavigationDestination(
            icon: Icon(Icons.handyman_outlined),
            selectedIcon: Icon(Icons.handyman_rounded, color: AppColors.gold),
            label: 'الصيانة',
          ),
          const NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded, color: AppColors.gold),
            label: 'المفكرة',
          ),
        ],
      ),
    );
  }
}
