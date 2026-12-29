import 'dart:io';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'settings_screen.dart';

class NotebookScreen extends StatefulWidget {
  final AppState state;
  const NotebookScreen({super.key, required this.state});

  @override
  State<NotebookScreen> createState() => _NotebookScreenState();
}

class _NotebookScreenState extends State<NotebookScreen> {
  String _category = 'الكل';
  String _query = '';
  int _tab = 0; // 0 = notes, 1 = screenshots gallery

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final notes = widget.state.notes.where((n) {
      if (_category != 'الكل' && n.category != _category) return false;
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      return n.title.toLowerCase().contains(q) || n.content.toLowerCase().contains(q);
    }).toList();

    final shots = widget.state.attachments;

    return Scaffold(
      appBar: AppBar(
        title: const Text('المفكرة والصور'),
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
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment(value: 0, icon: const Icon(Icons.menu_book_rounded, size: 18), label: Text('المفكرة (${widget.state.notes.length})')),
                ButtonSegment(value: 1, icon: const Icon(Icons.photo_library_rounded, size: 18), label: Text('السكرين شوت (${shots.length})')),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          if (_tab == 0) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'ابحث في المفكرة...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: ['الكل', ...NoteItem.categories].map((cat) {
                  final selected = _category == cat;
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(cat, style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Colors.white : null)),
                      selected: selected,
                      selectedColor: AppColors.navy,
                      onSelected: (_) => setState(() => _category = cat),
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: notes.isEmpty
                  ? EmptyStateWidget(
                      icon: Icons.edit_note_rounded,
                      title: 'مفكرتك فارغة',
                      subtitle: 'سجل ملاحظاتك السريعة وأفكارك ومعلومات العملاء مع إرفاق الصور.',
                      actionLabel: 'ملاحظة جديدة',
                      onAction: () => showAddNoteSheet(context, widget.state),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
                      itemCount: notes.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (ctx, i) {
                        final n = notes[i];
                        final palette = isDark ? AppColors.notePaletteDark : AppColors.notePalette;
                        final bg = palette[n.colorIndex % palette.length];
                        final imgs = widget.state.attachmentsFor('note', n.id);
                        return Card(
                          color: bg,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => showAddNoteSheet(context, widget.state, existing: n),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (n.isPinned)
                                        const Padding(
                                          padding: EdgeInsets.only(left: 6),
                                          child: Icon(Icons.push_pin_rounded, size: 16, color: AppColors.gold),
                                        ),
                                      Expanded(
                                        child: Text(n.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        icon: Icon(
                                          n.isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                                          size: 18,
                                          color: n.isPinned ? AppColors.gold : null,
                                        ),
                                        onPressed: () => widget.state.togglePinNote(n),
                                      ),
                                    ],
                                  ),
                                  if (n.content.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      n.content,
                                      maxLines: 5,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 13.5, height: 1.5),
                                    ),
                                  ],
                                  if (imgs.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      height: 68,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: imgs.length,
                                        separatorBuilder: (_, _) => const SizedBox(width: 6),
                                        itemBuilder: (_, idx) => ClipRRect(
                                          borderRadius: BorderRadius.circular(10),
                                          child: Image.file(
                                            File(imgs[idx].filePath),
                                            width: 68,
                                            height: 68,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.navy.withValues(alpha: 0.08),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(n.category, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                      ),
                                      const Spacer(),
                                      Text(
                                        formatArabicDateTime(n.updatedAt),
                                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondaryLight),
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
          ] else ...[
            Expanded(
              child: shots.isEmpty
                  ? EmptyStateWidget(
                      icon: Icons.photo_library_outlined,
                      title: 'معرض السكرين شوت فارغ',
                      subtitle: 'أضف أي سكرين شوت أو شارك صورة مباشرة من واتساب أو المعرض إلى تطبيق فكرني.',
                      actionLabel: 'إضافة سكرين شوت',
                      onAction: () async {
                        final paths = await showPickImageSheet(context);
                        for (final p in paths) {
                          await widget.state.addAttachment(
                            entityType: 'gallery',
                            entityId: 'general',
                            filePath: p,
                            caption: 'سكرين شوت ${formatArabicDate(DateTime.now())}',
                          );
                        }
                      },
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.88,
                      ),
                      itemCount: shots.length,
                      itemBuilder: (ctx, i) {
                        final a = shots[i];
                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => FullScreenImageViewer(
                                  imagePath: a.filePath,
                                  caption: a.caption.isEmpty ? AttachmentItem.entityLabel(a.entityType) : a.caption,
                                  onDelete: () => widget.state.deleteAttachment(a),
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: Image.file(
                                    File(a.filePath),
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Container(
                                      color: Colors.grey.shade300,
                                      child: const Icon(Icons.broken_image_rounded),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        a.caption.isEmpty ? AttachmentItem.entityLabel(a.entityType) : a.caption,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                                      ),
                                      Text(
                                        AttachmentItem.entityLabel(a.entityType),
                                        style: const TextStyle(fontSize: 10.5, color: AppColors.gold, fontWeight: FontWeight.w700),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          if (_tab == 0) {
            showAddNoteSheet(context, widget.state);
          } else {
            final paths = await showPickImageSheet(context);
            for (final p in paths) {
              await widget.state.addAttachment(
                entityType: 'gallery',
                entityId: 'general',
                filePath: p,
                caption: 'سكرين شوت ${formatArabicDate(DateTime.now())}',
              );
            }
          }
        },
        icon: Icon(_tab == 0 ? Icons.note_add_rounded : Icons.add_a_photo_rounded),
        label: Text(_tab == 0 ? 'ملاحظة' : 'سكرين شوت', style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
    );
  }
}

Future<void> showAddNoteSheet(
  BuildContext context,
  AppState state, {
  NoteItem? existing,
  String? initialContent,
  List<String> initialImagePaths = const [],
}) async {
  final titleCtrl = TextEditingController(text: existing?.title ?? '');
  final contentCtrl = TextEditingController(text: existing?.content ?? initialContent ?? '');
  String category = existing?.category ?? 'عام';
  int colorIndex = existing?.colorIndex ?? 0;
  bool isPinned = existing?.isPinned ?? false;
  final newImages = List<String>.from(initialImagePaths);

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final palette = isDark ? AppColors.notePaletteDark : AppColors.notePalette;
        return Padding(
          padding: EdgeInsets.fromLTRB(18, 0, 18, MediaQuery.of(ctx).viewInsets.bottom + 18),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(existing == null ? 'ملاحظة جديدة' : 'تعديل الملاحظة',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    ),
                    IconButton(
                      tooltip: 'تثبيت',
                      icon: Icon(isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                          color: isPinned ? AppColors.gold : null),
                      onPressed: () => setModalState(() => isPinned = !isPinned),
                    ),
                    if (existing != null)
                      IconButton(
                        tooltip: 'حذف',
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.crimson),
                        onPressed: () async {
                          await state.deleteNote(existing.id);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'عنوان الملاحظة *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: contentCtrl,
                  maxLines: 5,
                  decoration: const InputDecoration(labelText: 'اكتب التفاصيل هنا...'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'التصنيف'),
                  items: NoteItem.categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setModalState(() => category = v ?? 'عام'),
                ),
                const SizedBox(height: 12),
                const Text('لون البطاقة:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Row(
                  children: palette.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final col = entry.value;
                    final selected = idx == colorIndex;
                    return GestureDetector(
                      onTap: () => setModalState(() => colorIndex = idx),
                      child: Container(
                        margin: const EdgeInsets.only(left: 10),
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: col,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected ? AppColors.gold : AppColors.borderLight,
                            width: selected ? 2.5 : 1,
                          ),
                        ),
                        child: selected ? const Icon(Icons.check, size: 16, color: AppColors.gold) : null,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const Text('إرفاق سكرين شوت:', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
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
                  label: const Text('حفظ الملاحظة'),
                  onPressed: () async {
                    if (titleCtrl.text.trim().isEmpty && contentCtrl.text.trim().isEmpty) {
                      Navigator.pop(ctx);
                      return;
                    }
                    final now = DateTime.now();
                    final note = (existing ??
                            NoteItem(
                              id: const Uuid().v4(),
                              title: titleCtrl.text.trim().isEmpty ? 'ملاحظة بدون عنوان' : titleCtrl.text.trim(),
                              createdAt: now,
                              updatedAt: now,
                            ))
                        .copyWith(
                      title: titleCtrl.text.trim().isEmpty ? 'ملاحظة بدون عنوان' : titleCtrl.text.trim(),
                      content: contentCtrl.text.trim(),
                      category: category,
                      colorIndex: colorIndex,
                      isPinned: isPinned,
                    );
                    await state.saveNote(note, newImagePaths: newImages);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
