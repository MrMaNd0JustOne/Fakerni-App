import 'dart:io';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'settings_screen.dart';

class RemindersScreen extends StatefulWidget {
  final AppState state;
  const RemindersScreen({super.key, required this.state});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  String _filter = 'upcoming'; // upcoming, overdue, completed, all

  @override
  Widget build(BuildContext context) {
    final all = widget.state.reminders;
    final filtered = all.where((r) {
      if (_filter == 'completed') return r.isCompleted;
      if (_filter == 'overdue') return r.isOverdue;
      if (_filter == 'upcoming') return !r.isCompleted;
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('المواعيد والتذكيرات'),
        actions: [
          ConnectionBadgeButton(
            state: widget.state,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsScreen(state: widget.state))),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                _FilterChip(label: 'القادمة', value: 'upcoming', current: _filter, onSelect: (v) => setState(() => _filter = v)),
                const SizedBox(width: 8),
                _FilterChip(label: 'متأخرة', value: 'overdue', current: _filter, onSelect: (v) => setState(() => _filter = v)),
                const SizedBox(width: 8),
                _FilterChip(label: 'المكتملة', value: 'completed', current: _filter, onSelect: (v) => setState(() => _filter = v)),
                const SizedBox(width: 8),
                _FilterChip(label: 'الكل', value: 'all', current: _filter, onSelect: (v) => setState(() => _filter = v)),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? EmptyStateWidget(
                    icon: Icons.alarm_add_rounded,
                    title: 'لا توجد مواعيد هنا',
                    subtitle: 'أضف موعداً جديداً مع إرفاق السكرين شوت أو ربطه بعميل ليصلك إشعار تذكير.',
                    actionLabel: 'إضافة موعد جديد',
                    onAction: () => showAddReminderSheet(context, widget.state),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) {
                      final r = filtered[i];
                      final imgs = widget.state.attachmentsFor('reminder', r.id);
                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => showReminderDetailSheet(context, widget.state, r),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Checkbox(
                                  value: r.isCompleted,
                                  activeColor: AppColors.emerald,
                                  shape: const CircleBorder(),
                                  onChanged: (_) => widget.state.toggleReminderCompleted(r),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        r.title,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                          decoration: r.isCompleted ? TextDecoration.lineThrough : null,
                                        ),
                                      ),
                                      if (r.description.isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          r.description,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: (r.isOverdue ? AppColors.crimson : AppColors.gold).withValues(alpha: 0.14),
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.notifications_active_rounded,
                                                  size: 12,
                                                  color: r.isOverdue ? AppColors.crimson : AppColors.gold,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  formatArabicDateTime(r.remindAt),
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: r.isOverdue ? AppColors.crimson : AppColors.gold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (r.linkedName.isNotEmpty)
                                            Text(
                                              '• ${r.linkedName}',
                                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.sky),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                if (imgs.isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.file(
                                      File(imgs.first.filePath),
                                      width: 56,
                                      height: 56,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddReminderSheet(context, widget.state),
        icon: const Icon(Icons.add_alarm_rounded),
        label: const Text('موعد جديد', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final String value;
  final String current;
  final ValueChanged<String> onSelect;
  const _FilterChip({required this.label, required this.value, required this.current, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final selected = value == current;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Colors.white : null)),
      selected: selected,
      selectedColor: AppColors.navy,
      onSelected: (_) => onSelect(value),
    );
  }
}

Future<void> showAddReminderSheet(
  BuildContext context,
  AppState state, {
  ReminderItem? existing,
  String? preselectedCustomerId,
  String? preselectedTicketId,
  String? preselectedLinkedName,
  List<String> initialImagePaths = const [],
}) async {
  final titleCtrl = TextEditingController(text: existing?.title ?? '');
  final descCtrl = TextEditingController(text: existing?.description ?? '');
  DateTime selectedDate = existing?.remindAt ?? DateTime.now().add(const Duration(hours: 2));
  int leadMinutes = existing?.leadMinutes ?? 15;
  String category = existing?.category ?? 'followup';
  String? customerId = existing?.customerId ?? preselectedCustomerId;
  String? ticketId = existing?.ticketId ?? preselectedTicketId;
  String linkedName = existing?.linkedName ?? preselectedLinkedName ?? '';
  final newImages = List<String>.from(initialImagePaths);

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(18, 0, 18, MediaQuery.of(ctx).viewInsets.bottom + 18),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                existing == null ? 'إضافة موعد / تذكير جديد' : 'تعديل الموعد',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'عنوان التذكير *',
                  hintText: 'مثال: الاتصال بالعميل لتأكيد موعد الفني',
                  prefixIcon: Icon(Icons.alarm_rounded),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'تفاصيل أو ملاحظات',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.calendar_today_rounded, size: 17),
                      label: Text(formatArabicDate(selectedDate)),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime.now().subtract(const Duration(days: 1)),
                          lastDate: DateTime.now().add(const Duration(days: 730)),
                        );
                        if (picked != null) {
                          setModalState(() {
                            selectedDate = DateTime(
                              picked.year,
                              picked.month,
                              picked.day,
                              selectedDate.hour,
                              selectedDate.minute,
                            );
                          });
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.access_time_rounded, size: 17),
                      label: Text(TimeOfDay.fromDateTime(selectedDate).format(ctx)),
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: ctx,
                          initialTime: TimeOfDay.fromDateTime(selectedDate),
                        );
                        if (picked != null) {
                          setModalState(() {
                            selectedDate = DateTime(
                              selectedDate.year,
                              selectedDate.month,
                              selectedDate.day,
                              picked.hour,
                              picked.minute,
                            );
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      initialValue: leadMinutes,
                      decoration: const InputDecoration(labelText: 'وقت التنبيه'),
                      items: const [0, 15, 30, 60, 120, 1440]
                          .map((m) => DropdownMenuItem(value: m, child: Text(ReminderItem.leadLabel(m))))
                          .toList(),
                      onChanged: (v) => setModalState(() => leadMinutes = v ?? 15),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'التصنيف'),
                      items: const ['customer', 'maintenance', 'followup', 'personal']
                          .map((c) => DropdownMenuItem(value: c, child: Text(ReminderItem.categoryLabel(c))))
                          .toList(),
                      onChanged: (v) => setModalState(() => category = v ?? 'followup'),
                    ),
                  ),
                ],
              ),
              if (state.customers.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String?>(
                  initialValue: state.customers.any((c) => c.id == customerId) ? customerId : null,
                  decoration: const InputDecoration(
                    labelText: 'ربط بعميل (اختياري)',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('بدون عميل')),
                    ...state.customers.map((c) => DropdownMenuItem<String?>(value: c.id, child: Text(c.name))),
                  ],
                  onChanged: (v) {
                    setModalState(() {
                      customerId = v;
                      linkedName = v == null ? '' : state.customers.firstWhere((c) => c.id == v).name;
                    });
                  },
                ),
              ],
              const SizedBox(height: 12),
              const Text('سكرين شوت أو صور مرفقة للتذكير:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              ImagePreviewStrip(
                paths: newImages,
                onAdd: () async {
                  final picked = await showPickImageSheet(ctx);
                  if (picked.isNotEmpty) setModalState(() => newImages.addAll(picked));
                },
                onRemove: (idx) => setModalState(() => newImages.removeAt(idx)),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.notifications_active_rounded),
                label: Text(existing == null ? 'حفظ وجدولة التذكير' : 'حفظ التعديل'),
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('من فضلك أدخل عنوان التذكير')),
                    );
                    return;
                  }
                  final now = DateTime.now();
                  final item = (existing ??
                          ReminderItem(
                            id: const Uuid().v4(),
                            notificationId: DateTime.now().millisecondsSinceEpoch % 1000000,
                            title: titleCtrl.text.trim(),
                            remindAt: selectedDate,
                            createdAt: now,
                            updatedAt: now,
                          ))
                      .copyWith(
                    title: titleCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                    remindAt: selectedDate,
                    leadMinutes: leadMinutes,
                    category: category,
                    customerId: customerId,
                    ticketId: ticketId,
                    linkedName: linkedName,
                  );
                  await state.saveReminder(item, newImagePaths: newImages);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم حفظ الموعد وجدولة إشعار التذكير بنجاح')),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showReminderDetailSheet(BuildContext context, AppState state, ReminderItem r) async {
  final imgs = state.attachmentsFor('reminder', r.id);
  final customer = r.customerId != null
      ? state.customers.cast<Customer?>().firstWhere((c) => c?.id == r.customerId, orElse: () => null)
      : null;

  await showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(r.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
              IconButton(
                tooltip: 'تعديل',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () {
                  Navigator.pop(ctx);
                  showAddReminderSheet(context, state, existing: r);
                },
              ),
              IconButton(
                tooltip: 'حذف',
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.crimson),
                onPressed: () async {
                  await state.deleteReminder(r);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.alarm_rounded, size: 16, color: AppColors.gold),
              const SizedBox(width: 6),
              Text(
                '${formatArabicDateTime(r.remindAt)} • ${ReminderItem.leadLabel(r.leadMinutes)}',
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.gold),
              ),
            ],
          ),
          if (r.description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(r.description, style: const TextStyle(fontSize: 14)),
          ],
          if (customer != null) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.goldSoft,
                  child: Icon(Icons.person_rounded, color: AppColors.gold),
                ),
                title: Text(customer.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(customer.phone),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.call_rounded, color: AppColors.emerald),
                      onPressed: () => launchPhoneCall(customer.phone),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chat_rounded, color: AppColors.emerald),
                      onPressed: () => launchWhatsApp(customer.phone),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (imgs.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text('الصور والسكرين شوت المرفقة:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            const SizedBox(height: 8),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: imgs.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FullScreenImageViewer(
                        imagePath: imgs[i].filePath,
                        caption: r.title,
                        onDelete: () => state.deleteAttachment(imgs[i]),
                      ),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(File(imgs[i].filePath), width: 92, height: 92, fit: BoxFit.cover),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  icon: Icon(r.isCompleted ? Icons.replay_rounded : Icons.check_circle_rounded),
                  label: Text(r.isCompleted ? 'إعادة التفعيل' : 'تم الإنجاز'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: r.isCompleted ? AppColors.navy : AppColors.emerald,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    await state.toggleReminderCompleted(r);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.add_a_photo_rounded),
                label: const Text('صورة'),
                onPressed: () async {
                  final picked = await showPickImageSheet(ctx);
                  for (final p in picked) {
                    await state.addAttachment(entityType: 'reminder', entityId: r.id, filePath: p, caption: r.title);
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
