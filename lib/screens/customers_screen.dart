import 'dart:io';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'maintenance_screen.dart';
import 'reminders_screen.dart';
import 'settings_screen.dart';

class CustomersScreen extends StatefulWidget {
  final AppState state;
  const CustomersScreen({super.key, required this.state});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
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
    final list = widget.state.customers.where((c) {
      if (q.isEmpty) return true;
      return c.name.toLowerCase().contains(q) ||
          c.phone.contains(q) ||
          c.area.toLowerCase().contains(q) ||
          c.branch.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('العملاء (${widget.state.customers.length})'),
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
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'ابحث بالاسم أو رقم التليفون أو الفرع...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? EmptyStateWidget(
                    icon: Icons.people_outline_rounded,
                    title: _query.isEmpty ? 'لا يوجد عملاء بعد' : 'لا توجد نتائج مطابقة',
                    subtitle: 'أضف بيانات عملائك مع أرقامهم ومرفقاتهم للوصول السريع أوفلاين وأونلاين.',
                    actionLabel: 'إضافة عميل جديد',
                    onAction: () => showAddCustomerSheet(context, widget.state),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) {
                      final c = list[i];
                      final ticketsCount = widget.state.tickets.where((t) => t.customerId == c.id).length;
                      final shotsCount = widget.state.attachmentsFor('customer', c.id).length;
                      return Card(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => CustomerDetailScreen(state: widget.state, customerId: c.id)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: AppColors.navy.withValues(alpha: 0.1),
                                  child: Text(
                                    c.name.isNotEmpty ? c.name.characters.first : '؟',
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.navy),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(c.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                                      const SizedBox(height: 2),
                                      Text(c.phone, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          SyncStatusChip(syncStatus: c.syncStatus),
                                          if (c.branch.isNotEmpty)
                                            Text(c.branch, style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight)),
                                          if (ticketsCount > 0)
                                            Text('• $ticketsCount صيانة', style: const TextStyle(fontSize: 11, color: AppColors.violet, fontWeight: FontWeight.w700)),
                                          if (shotsCount > 0)
                                            Text('• $shotsCount صور', style: const TextStyle(fontSize: 11, color: AppColors.sky, fontWeight: FontWeight.w700)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  children: [
                                    IconButton(
                                      tooltip: 'اتصال',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(Icons.call_rounded, color: AppColors.emerald),
                                      onPressed: () => launchPhoneCall(c.phone),
                                    ),
                                    IconButton(
                                      tooltip: 'واتساب',
                                      visualDensity: VisualDensity.compact,
                                      icon: const Icon(Icons.chat_rounded, color: AppColors.emerald),
                                      onPressed: () => launchWhatsApp(c.phone),
                                    ),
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
        onPressed: () => showAddCustomerSheet(context, widget.state),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('عميل جديد', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
    );
  }
}

Future<void> showAddCustomerSheet(
  BuildContext context,
  AppState state, {
  Customer? existing,
  List<String> initialImagePaths = const [],
}) async {
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
  final phone2Ctrl = TextEditingController(text: existing?.secondaryPhone ?? '');
  final areaCtrl = TextEditingController(text: existing?.area ?? '');
  final branchCtrl = TextEditingController(text: existing?.branch ?? '');
  final addrCtrl = TextEditingController(text: existing?.address ?? '');
  final notesCtrl = TextEditingController(text: existing?.notes ?? '');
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
              Text(existing == null ? 'إضافة عميل جديد' : 'تعديل بيانات العميل',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'اسم العميل *', prefixIcon: Icon(Icons.person_outline_rounded)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'رقم الموبايل *', prefixIcon: Icon(Icons.phone_outlined)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phone2Ctrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'رقم إضافي (اختياري)', prefixIcon: Icon(Icons.phone_android_outlined)),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: areaCtrl,
                      decoration: const InputDecoration(labelText: 'المنطقة / المحافظة'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: branchCtrl,
                      decoration: const InputDecoration(labelText: 'الفرع'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: addrCtrl,
                decoration: const InputDecoration(labelText: 'العنوان بالتفصيل', prefixIcon: Icon(Icons.location_on_outlined)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'ملاحظات عن العميل', prefixIcon: Icon(Icons.notes_rounded)),
              ),
              const SizedBox(height: 12),
              const Text('مرفقات / سكرين شوت للعميل:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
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
                label: Text(existing == null ? 'حفظ العميل' : 'حفظ التعديلات'),
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty || phoneCtrl.text.trim().isEmpty) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('من فضلك أدخل اسم العميل ورقم الموبايل')),
                    );
                    return;
                  }
                  final now = DateTime.now();
                  final c = (existing ??
                          Customer(
                            id: const Uuid().v4(),
                            name: nameCtrl.text.trim(),
                            phone: phoneCtrl.text.trim(),
                            createdAt: now,
                            updatedAt: now,
                          ))
                      .copyWith(
                    name: nameCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    secondaryPhone: phone2Ctrl.text.trim(),
                    area: areaCtrl.text.trim(),
                    branch: branchCtrl.text.trim(),
                    address: addrCtrl.text.trim(),
                    notes: notesCtrl.text.trim(),
                  );
                  await state.saveCustomer(c, newImagePaths: newImages);
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ بيانات العميل')));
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

class CustomerDetailScreen extends StatelessWidget {
  final AppState state;
  final String customerId;

  const CustomerDetailScreen({super.key, required this.state, required this.customerId});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (ctx, _) {
        final customer = state.customers.cast<Customer?>().firstWhere((c) => c?.id == customerId, orElse: () => null);
        if (customer == null) {
          return Scaffold(appBar: AppBar(), body: const Center(child: Text('تم حذف هذا العميل')));
        }
        final tickets = state.tickets.where((t) => t.customerId == customer.id).toList();
        final reminders = state.reminders.where((r) => r.customerId == customer.id).toList();
        final shots = state.attachmentsFor('customer', customer.id);

        return Scaffold(
          appBar: AppBar(
            title: Text(customer.name),
            actions: [
              IconButton(
                tooltip: 'تعديل',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => showAddCustomerSheet(context, state, existing: customer),
              ),
              IconButton(
                tooltip: 'حذف',
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.crimson),
                onPressed: () async {
                  await state.deleteCustomer(customer.id);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: AppColors.navy,
                            child: Text(
                              customer.name.isNotEmpty ? customer.name.characters.first : '؟',
                              style: const TextStyle(color: AppColors.goldLight, fontSize: 20, fontWeight: FontWeight.w800),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(customer.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                                const SizedBox(height: 4),
                                SyncStatusChip(syncStatus: customer.syncStatus),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _InfoRow(icon: Icons.phone_rounded, label: 'الموبايل', value: customer.phone),
                      if (customer.secondaryPhone.isNotEmpty)
                        _InfoRow(icon: Icons.phone_android_rounded, label: 'إضافي', value: customer.secondaryPhone),
                      if (customer.area.isNotEmpty || customer.branch.isNotEmpty)
                        _InfoRow(
                          icon: Icons.storefront_rounded,
                          label: 'المنطقة / الفرع',
                          value: [customer.area, customer.branch].where((s) => s.isNotEmpty).join(' • '),
                        ),
                      if (customer.address.isNotEmpty)
                        _InfoRow(icon: Icons.location_on_rounded, label: 'العنوان', value: customer.address),
                      if (customer.notes.isNotEmpty) _InfoRow(icon: Icons.notes_rounded, label: 'ملاحظات', value: customer.notes),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.emerald, foregroundColor: Colors.white),
                              icon: const Icon(Icons.call_rounded),
                              label: const Text('اتصال'),
                              onPressed: () => launchPhoneCall(customer.phone),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.chat_rounded, color: AppColors.emerald),
                              label: const Text('واتساب'),
                              onPressed: () => launchWhatsApp(customer.phone, message: 'أهلاً أستاذ ${customer.name}، بخصوص طلبكم من قباني للأثاث'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.add_alarm_rounded),
                      label: const Text('إضافة موعد'),
                      onPressed: () => showAddReminderSheet(
                        context,
                        state,
                        preselectedCustomerId: customer.id,
                        preselectedLinkedName: customer.name,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.handyman_rounded),
                      label: const Text('طلب صيانة'),
                      onPressed: () => showAddTicketSheet(
                        context,
                        state,
                        preselectedCustomerId: customer.id,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SectionHeader(
                title: 'السكرين شوت والصور (${shots.length})',
                actionText: '+ إضافة',
                onAction: () async {
                  final picked = await showPickImageSheet(context);
                  for (final p in picked) {
                    await state.addAttachment(entityType: 'customer', entityId: customer.id, filePath: p, caption: customer.name);
                  }
                },
              ),
              if (shots.isEmpty)
                const Text('لا توجد صور مرفقة بعد.', style: TextStyle(fontSize: 13, color: AppColors.textSecondaryLight))
              else
                SizedBox(
                  height: 92,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: shots.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FullScreenImageViewer(
                            imagePath: shots[i].filePath,
                            caption: customer.name,
                            onDelete: () => state.deleteAttachment(shots[i]),
                          ),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(File(shots[i].filePath), width: 92, height: 92, fit: BoxFit.cover),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              SectionHeader(title: 'طلبات الصيانة (${tickets.length})'),
              if (tickets.isEmpty)
                const Text('لا توجد طلبات صيانة لهذا العميل.', style: TextStyle(fontSize: 13, color: AppColors.textSecondaryLight))
              else
                ...tickets.map((t) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          title: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text(t.invoiceNumber.isNotEmpty ? t.invoiceNumber : t.productName),
                          trailing: TicketStatusBadge(status: t.status),
                          onTap: () => showTicketDetailSheet(context, state, t),
                        ),
                      ),
                    )),
              const SizedBox(height: 16),
              SectionHeader(title: 'المواعيد والتذكيرات (${reminders.length})'),
              if (reminders.isEmpty)
                const Text('لا توجد مواعيد لهذا العميل.', style: TextStyle(fontSize: 13, color: AppColors.textSecondaryLight))
              else
                ...reminders.map((r) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: Icon(
                            r.isCompleted ? Icons.check_circle_rounded : Icons.alarm_rounded,
                            color: r.isCompleted ? AppColors.emerald : AppColors.gold,
                          ),
                          title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(formatArabicDateTime(r.remindAt)),
                          onTap: () => showReminderDetailSheet(context, state, r),
                        ),
                      ),
                    )),
            ],
          ),
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: AppColors.gold),
          const SizedBox(width: 8),
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}
