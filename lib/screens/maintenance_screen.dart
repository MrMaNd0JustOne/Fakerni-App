import 'dart:io';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'reminders_screen.dart';
import 'settings_screen.dart';

class MaintenanceScreen extends StatefulWidget {
  final AppState state;
  const MaintenanceScreen({super.key, required this.state});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> {
  String _statusFilter = 'all';
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final list = widget.state.tickets.where((t) {
      if (_statusFilter != 'all' && t.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      return t.title.toLowerCase().contains(q) ||
          t.customerName.toLowerCase().contains(q) ||
          t.invoiceNumber.toLowerCase().contains(q) ||
          t.productName.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('طلبات الصيانة (${widget.state.tickets.length})'),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'بحث بعنوان الطلب، العميل، أو رقم الفاتورة...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: ['all', ...TicketStatus.all].map((s) {
                final selected = _statusFilter == s;
                return Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: ChoiceChip(
                    label: Text(
                      s == 'all' ? 'الكل' : TicketStatus.label(s),
                      style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Colors.white : null),
                    ),
                    selected: selected,
                    selectedColor: AppColors.navy,
                    onSelected: (_) => setState(() => _statusFilter = s),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? EmptyStateWidget(
                    icon: Icons.handyman_outlined,
                    title: 'لا توجد طلبات صيانة',
                    subtitle: 'سجل طلبات صيانة العملاء مع صور العطل والفاتورة وموعد الزيارة.',
                    actionLabel: 'إضافة طلب صيانة',
                    onAction: () => showAddTicketSheet(context, widget.state),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) {
                      final t = list[i];
                      final imgs = widget.state.attachmentsFor('ticket', t.id);
                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => showTicketDetailSheet(context, widget.state, t),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(t.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                                          if (t.customerName.isNotEmpty || t.productName.isNotEmpty) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              [
                                                if (t.customerName.isNotEmpty) t.customerName,
                                                if (t.productName.isNotEmpty) t.productName,
                                              ].join(' • '),
                                              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondaryLight),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    TicketStatusBadge(status: t.status),
                                  ],
                                ),
                                if (t.issueDescription.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(t.issueDescription, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                                ],
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    PriorityBadge(priority: t.priority),
                                    const SizedBox(width: 10),
                                    SyncStatusChip(syncStatus: t.syncStatus),
                                    const Spacer(),
                                    if (t.invoiceNumber.isNotEmpty)
                                      Text(
                                        t.invoiceNumber,
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.gold),
                                      ),
                                    if (imgs.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      Row(
                                        children: [
                                          const Icon(Icons.photo_rounded, size: 14, color: AppColors.sky),
                                          const SizedBox(width: 3),
                                          Text('${imgs.length}', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.sky)),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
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
        onPressed: () => showAddTicketSheet(context, widget.state),
        icon: const Icon(Icons.add_rounded),
        label: const Text('طلب صيانة', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
    );
  }
}

Future<void> showAddTicketSheet(
  BuildContext context,
  AppState state, {
  MaintenanceTicket? existing,
  String? preselectedCustomerId,
  List<String> initialImagePaths = const [],
}) async {
  final titleCtrl = TextEditingController(text: existing?.title ?? '');
  final invoiceCtrl = TextEditingController(text: existing?.invoiceNumber ?? '');
  final productCtrl = TextEditingController(text: existing?.productName ?? '');
  final descCtrl = TextEditingController(text: existing?.issueDescription ?? '');
  final techCtrl = TextEditingController(text: existing?.technicianNotes ?? '');
  String status = existing?.status ?? TicketStatus.open;
  String priority = existing?.priority ?? TicketPriority.normal;
  String? customerId = existing?.customerId ?? preselectedCustomerId;
  DateTime? scheduledDate = existing?.scheduledDate;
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
              Text(existing == null ? 'طلب صيانة جديد' : 'تعديل طلب الصيانة',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'عنوان المشكلة / الطلب *',
                  hintText: 'مثال: ضبط مفصلات أو تغيير قماش كرسي',
                  prefixIcon: Icon(Icons.handyman_outlined),
                ),
              ),
              const SizedBox(height: 10),
              if (state.customers.isNotEmpty) ...[
                DropdownButtonFormField<String?>(
                  initialValue: state.customers.any((c) => c.id == customerId) ? customerId : null,
                  decoration: const InputDecoration(labelText: 'العميل', prefixIcon: Icon(Icons.person_outline_rounded)),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('بدون تحديد عميل')),
                    ...state.customers.map((c) => DropdownMenuItem<String?>(value: c.id, child: Text(c.name))),
                  ],
                  onChanged: (v) => setModalState(() => customerId = v),
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: invoiceCtrl,
                      decoration: const InputDecoration(labelText: 'رقم الفاتورة'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: productCtrl,
                      decoration: const InputDecoration(labelText: 'المنتج / الغرفة'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: const InputDecoration(labelText: 'الحالة'),
                      items: TicketStatus.all
                          .map((s) => DropdownMenuItem(value: s, child: Text(TicketStatus.label(s))))
                          .toList(),
                      onChanged: (v) => setModalState(() => status = v ?? TicketStatus.open),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: priority,
                      decoration: const InputDecoration(labelText: 'الأولوية'),
                      items: TicketPriority.all
                          .map((p) => DropdownMenuItem(value: p, child: Text(TicketPriority.label(p))))
                          .toList(),
                      onChanged: (v) => setModalState(() => priority = v ?? TicketPriority.normal),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.event_rounded, size: 18),
                label: Text(scheduledDate == null ? 'تحديد موعد زيارة الصيانة (اختياري)' : 'موعد الزيارة: ${formatArabicDateTime(scheduledDate!)}'),
                onPressed: () async {
                  final d = await showDatePicker(
                    context: ctx,
                    initialDate: scheduledDate ?? DateTime.now().add(const Duration(days: 1)),
                    firstDate: DateTime.now().subtract(const Duration(days: 30)),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (d == null || !ctx.mounted) return;
                  final t = await showTimePicker(context: ctx, initialTime: const TimeOfDay(hour: 12, minute: 0));
                  setModalState(() {
                    scheduledDate = DateTime(d.year, d.month, d.day, t?.hour ?? 12, t?.minute ?? 0);
                  });
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'وصف العطل بالتفصيل'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: techCtrl,
                decoration: const InputDecoration(labelText: 'ملاحظات الفني / قطع الغيار'),
              ),
              const SizedBox(height: 12),
              const Text('صور العطل أو سكرين شوت الفاتورة:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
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
                icon: const Icon(Icons.save_rounded),
                label: Text(existing == null ? 'حفظ طلب الصيانة' : 'حفظ التعديلات'),
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('من فضلك أدخل عنوان طلب الصيانة')),
                    );
                    return;
                  }
                  final selectedCustomer = customerId != null
                      ? state.customers.cast<Customer?>().firstWhere((c) => c?.id == customerId, orElse: () => null)
                      : null;
                  final now = DateTime.now();
                  final t = (existing ??
                          MaintenanceTicket(
                            id: const Uuid().v4(),
                            title: titleCtrl.text.trim(),
                            createdAt: now,
                            updatedAt: now,
                          ))
                      .copyWith(
                    title: titleCtrl.text.trim(),
                    customerId: customerId,
                    customerName: selectedCustomer?.name ?? existing?.customerName ?? '',
                    invoiceNumber: invoiceCtrl.text.trim(),
                    productName: productCtrl.text.trim(),
                    status: status,
                    priority: priority,
                    scheduledDate: scheduledDate,
                    issueDescription: descCtrl.text.trim(),
                    technicianNotes: techCtrl.text.trim(),
                  );
                  await state.saveTicket(t, newImagePaths: newImages);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ طلب الصيانة بنجاح')));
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

Future<void> showTicketDetailSheet(BuildContext context, AppState state, MaintenanceTicket t) async {
  final imgs = state.attachmentsFor('ticket', t.id);

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(t.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () {
                    Navigator.pop(ctx);
                    showAddTicketSheet(context, state, existing: t);
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.crimson),
                  onPressed: () async {
                    await state.deleteTicket(t.id);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                TicketStatusBadge(status: t.status),
                PriorityBadge(priority: t.priority),
                SyncStatusChip(syncStatus: t.syncStatus),
              ],
            ),
            const Divider(height: 24),
            if (t.customerName.isNotEmpty) Text('العميل: ${t.customerName}', style: const TextStyle(fontWeight: FontWeight.w700)),
            if (t.invoiceNumber.isNotEmpty) Text('رقم الفاتورة: ${t.invoiceNumber}'),
            if (t.productName.isNotEmpty) Text('المنتج: ${t.productName}'),
            if (t.scheduledDate != null) Text('موعد الزيارة: ${formatArabicDateTime(t.scheduledDate!)}', style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
            if (t.issueDescription.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(t.issueDescription),
            ],
            if (t.technicianNotes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('ملاحظات الفني: ${t.technicianNotes}', style: const TextStyle(color: AppColors.sky, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 14),
            const Text('تغيير الحالة سريعاً:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: TicketStatus.all.map((s) {
                final active = s == t.status;
                return ChoiceChip(
                  label: Text(TicketStatus.label(s), style: TextStyle(fontSize: 11.5, color: active ? Colors.white : null, fontWeight: FontWeight.w700)),
                  selected: active,
                  selectedColor: AppColors.navy,
                  onSelected: (_) async {
                    await state.saveTicket(t.copyWith(status: s));
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                );
              }).toList(),
            ),
            if (imgs.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text('الصور المرفقة:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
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
                          caption: t.title,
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
                    icon: const Icon(Icons.add_alarm_rounded),
                    label: const Text('إضافة تذكير'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      showAddReminderSheet(
                        context,
                        state,
                        preselectedCustomerId: t.customerId,
                        preselectedTicketId: t.id,
                        preselectedLinkedName: t.customerName.isNotEmpty ? t.customerName : t.title,
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.add_a_photo_rounded),
                  label: const Text('صورة'),
                  onPressed: () async {
                    final picked = await showPickImageSheet(ctx);
                    for (final p in picked) {
                      await state.addAttachment(entityType: 'ticket', entityId: t.id, filePath: p, caption: t.title);
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
