import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../services/app_state.dart';
import '../services/media_service.dart';
import '../theme/app_theme.dart';

String formatArabicDateTime(DateTime dt) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(dt.year, dt.month, dt.day);
  final diff = target.difference(today).inDays;
  final timeStr = DateFormat('h:mm a', 'ar').format(dt);
  if (diff == 0) return 'اليوم • $timeStr';
  if (diff == 1) return 'غداً • $timeStr';
  if (diff == -1) return 'أمس • $timeStr';
  return '${DateFormat('d MMM', 'ar').format(dt)} • $timeStr';
}

String formatArabicDate(DateTime dt) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(dt.year, dt.month, dt.day);
  final diff = target.difference(today).inDays;
  if (diff == 0) return 'اليوم';
  if (diff == 1) return 'غداً';
  if (diff == -1) return 'أمس';
  return DateFormat('EEEE، d MMM', 'ar').format(dt);
}

Future<void> launchPhoneCall(String phone) async {
  final clean = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (clean.isEmpty) return;
  final uri = Uri(scheme: 'tel', path: clean);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri);
  }
}

Future<void> launchWhatsApp(String phone, {String message = ''}) async {
  var clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
  if (clean.isEmpty) return;
  if (clean.startsWith('01') && clean.length == 11) {
    clean = '2$clean'; // Egypt country code
  }
  final uri = Uri.parse(
    'https://wa.me/$clean${message.isNotEmpty ? '?text=${Uri.encodeComponent(message)}' : ''}',
  );
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

Future<void> launchExternalUrl(String url) async {
  final uri = Uri.parse(url);
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

class SyncStatusChip extends StatelessWidget {
  final String syncStatus;
  const SyncStatusChip({super.key, required this.syncStatus});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    IconData icon;
    String text;
    switch (syncStatus) {
      case SyncStatus.synced:
        bg = AppColors.emeraldSoft;
        fg = AppColors.emerald;
        icon = Icons.cloud_done_rounded;
        text = 'متزامن';
        break;
      case SyncStatus.pending:
        bg = AppColors.amberSoft;
        fg = AppColors.amber;
        icon = Icons.cloud_upload_rounded;
        text = 'بانتظار الرفع';
        break;
      case SyncStatus.error:
        bg = AppColors.crimsonSoft;
        fg = AppColors.crimson;
        icon = Icons.cloud_off_rounded;
        text = 'إعادة المحاولة';
        break;
      default:
        bg = AppColors.skySoft;
        fg = AppColors.sky;
        icon = Icons.smartphone_rounded;
        text = 'محلي';
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isDark ? fg.withValues(alpha: 0.18) : bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: fg),
          ),
        ],
      ),
    );
  }
}

class TicketStatusBadge extends StatelessWidget {
  final String status;
  const TicketStatusBadge({super.key, required this.status});

  Color get color {
    switch (status) {
      case TicketStatus.done:
        return AppColors.emerald;
      case TicketStatus.inProgress:
        return AppColors.sky;
      case TicketStatus.scheduled:
        return AppColors.violet;
      case TicketStatus.review:
        return AppColors.amber;
      case TicketStatus.cancelled:
        return AppColors.crimson;
      default:
        return AppColors.navyLight;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        TicketStatus.label(status),
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c),
      ),
    );
  }
}

class PriorityBadge extends StatelessWidget {
  final String priority;
  const PriorityBadge({super.key, required this.priority});

  Color get color {
    switch (priority) {
      case TicketPriority.urgent:
        return AppColors.crimson;
      case TicketPriority.high:
        return AppColors.amber;
      case TicketPriority.low:
        return AppColors.emerald;
      default:
        return AppColors.sky;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = color;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          TicketPriority.label(priority),
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: c),
        ),
      ],
    );
  }
}

class ConnectionBadgeButton extends StatelessWidget {
  final AppState state;
  final VoidCallback onTap;
  const ConnectionBadgeButton({super.key, required this.state, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final Color dotColor;
    final String label;
    if (state.isSyncing) {
      dotColor = AppColors.gold;
      label = 'مزامنة...';
    } else if (!state.isOnline) {
      dotColor = AppColors.crimson;
      label = 'أوفلاين';
    } else if (state.isCrmConnected) {
      dotColor = AppColors.emerald;
      label = 'CRM متصل';
    } else {
      dotColor = AppColors.amber;
      label = 'أونلاين';
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: dotColor.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: dotColor.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state.isSyncing)
              SizedBox(
                width: 10,
                height: 10,
                child: CircularProgressIndicator(strokeWidth: 1.8, color: dotColor),
              )
            else
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
              ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: dotColor),
            ),
            if (state.pendingSyncCount > 0) ...[
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: dotColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${state.pendingSyncCount}',
                  style: const TextStyle(fontSize: 9.5, color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: cs.secondary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(icon, size: 36, color: cs.secondary),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(fontSize: 13, color: cs.onSurface.withValues(alpha: 0.65)),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add_rounded),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<List<String>> showPickImageSheet(BuildContext context) async {
  final media = MediaService.instance;
  final result = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('إرفاق سكرين شوت أو صورة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.goldSoft,
                child: Icon(Icons.photo_library_rounded, color: AppColors.gold),
              ),
              title: const Text('اختيار من المعرض (متعدد)', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('أضف سكرين شوت أو أكثر من الجهاز'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.skySoft,
                child: Icon(Icons.camera_alt_rounded, color: AppColors.sky),
              ),
              title: const Text('التقاط بالكاميرا', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('صوّر الفاتورة أو العطل مباشرة'),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
          ],
        ),
      ),
    ),
  );
  if (result == 'camera') {
    final p = await media.pickImage(fromCamera: true);
    return p != null ? [p] : [];
  } else if (result == 'gallery') {
    return media.pickMultipleImages();
  }
  return [];
}

class ImagePreviewStrip extends StatelessWidget {
  final List<String> paths;
  final VoidCallback onAdd;
  final void Function(int index)? onRemove;

  const ImagePreviewStrip({
    super.key,
    required this.paths,
    required this.onAdd,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: 86,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          InkWell(
            onTap: onAdd,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: cs.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cs.secondary.withValues(alpha: 0.45), style: BorderStyle.solid),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_a_photo_rounded, color: cs.secondary, size: 24),
                  const SizedBox(height: 4),
                  Text('إرفاق صورة', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: cs.secondary)),
                ],
              ),
            ),
          ),
          ...paths.asMap().entries.map((entry) {
            final idx = entry.key;
            final path = entry.value;
            return Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Stack(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => FullScreenImageViewer(imagePath: path)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(
                        File(path),
                        width: 82,
                        height: 82,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 82,
                          height: 82,
                          color: Colors.grey.shade300,
                          child: const Icon(Icons.broken_image_rounded),
                        ),
                      ),
                    ),
                  ),
                  if (onRemove != null)
                    Positioned(
                      top: 4,
                      left: 4,
                      child: GestureDetector(
                        onTap: () => onRemove!(idx),
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                          child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class FullScreenImageViewer extends StatelessWidget {
  final String imagePath;
  final String caption;
  final VoidCallback? onDelete;

  const FullScreenImageViewer({
    super.key,
    required this.imagePath,
    this.caption = '',
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(caption.isEmpty ? 'عرض الصورة' : caption, style: const TextStyle(color: Colors.white, fontSize: 16)),
        actions: [
          IconButton(
            tooltip: 'مشاركة',
            icon: const Icon(Icons.share_rounded),
            onPressed: () {
              SharePlus.instance.share(
                ShareParams(files: [XFile(imagePath)], text: caption.isEmpty ? null : caption),
              );
            },
          ),
          if (onDelete != null)
            IconButton(
              tooltip: 'حذف',
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.crimson),
              onPressed: () {
                onDelete!();
                Navigator.pop(context);
              },
            ),
        ],
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4.5,
          child: Image.file(
            File(imagePath),
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(Icons.broken_image_rounded, color: Colors.white54, size: 64),
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionText;
  final VoidCallback? onAction;

  const SectionHeader({super.key, required this.title, this.actionText, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
          ),
          if (actionText != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionText!,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}
