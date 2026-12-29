import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import 'crm_service.dart';
import 'database_service.dart';
import 'media_service.dart';
import 'notification_service.dart';

class AppState extends ChangeNotifier {
  final DatabaseService db = DatabaseService.instance;
  final NotificationService notifications = NotificationService.instance;
  final MediaService media = MediaService.instance;
  final CrmService crm = CrmService();
  static const _uuid = Uuid();

  bool isInitialized = false;
  bool isDarkMode = false;
  bool isOnline = true;
  bool isSyncing = false;
  String? lastSyncMessage;
  DateTime? lastSyncTime;

  String crmUrl = CrmService.defaultBaseUrl;
  String crmUsername = '';
  String crmAccessKey = '';
  bool isCrmConnected = false;

  List<Customer> customers = [];
  List<MaintenanceTicket> tickets = [];
  List<ReminderItem> reminders = [];
  List<NoteItem> notes = [];
  List<AttachmentItem> attachments = [];
  List<Map<String, dynamic>> syncLogs = [];
  int pendingSyncCount = 0;

  StreamSubscription<List<ConnectivityResult>>? _connSub;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    isDarkMode = prefs.getBool('dark_mode') ?? false;
    crmUrl = prefs.getString('crm_url') ?? CrmService.defaultBaseUrl;
    crmUsername = prefs.getString('crm_username') ?? '';
    crmAccessKey = prefs.getString('crm_access_key') ?? '';
    final lastSyncStr = prefs.getString('last_sync_time');
    if (lastSyncStr != null) lastSyncTime = DateTime.tryParse(lastSyncStr);
    crm.baseUrl = crmUrl;

    await notifications.init();
    await refreshAll();

    // Check connectivity & listen for changes
    final results = await Connectivity().checkConnectivity();
    isOnline = results.any((r) => r != ConnectivityResult.none);
    _connSub = Connectivity().onConnectivityChanged.listen((results) {
      final onlineNow = results.any((r) => r != ConnectivityResult.none);
      if (onlineNow != isOnline) {
        isOnline = onlineNow;
        notifyListeners();
        if (onlineNow && crmUsername.isNotEmpty && crmAccessKey.isNotEmpty) {
          syncWithCrm(silent: true);
        }
      }
    });

    if (isOnline && crmUsername.isNotEmpty && crmAccessKey.isNotEmpty) {
      // Quietly validate session in background
      _connectSilent();
    }

    isInitialized = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _connSub?.cancel();
    super.dispose();
  }

  Future<void> _connectSilent() async {
    final res = await crm.login(username: crmUsername, accessKey: crmAccessKey);
    isCrmConnected = res.success;
    notifyListeners();
  }

  Future<void> toggleDarkMode(bool value) async {
    isDarkMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', value);
    notifyListeners();
  }

  Future<void> refreshAll() async {
    customers = await db.getCustomers();
    tickets = await db.getTickets();
    reminders = await db.getReminders();
    notes = await db.getNotes();
    attachments = await db.getAttachments();
    syncLogs = await db.getSyncLogs();
    pendingSyncCount = await db.getPendingCount();
    notifyListeners();
  }

  List<AttachmentItem> attachmentsFor(String entityType, String entityId) {
    return attachments.where((a) => a.entityType == entityType && a.entityId == entityId).toList();
  }

  // ---- CUSTOMERS ----
  Future<Customer> saveCustomer(Customer customer, {List<String> newImagePaths = const []}) async {
    final updated = customer.copyWith(
      syncStatus: isCrmConnected ? SyncStatus.pending : (customer.crmId != null ? SyncStatus.pending : SyncStatus.local),
      updatedAt: DateTime.now(),
    );
    await db.upsertCustomer(updated);
    for (final path in newImagePaths) {
      await db.insertAttachment(AttachmentItem(
        id: _uuid.v4(),
        entityType: 'customer',
        entityId: updated.id,
        filePath: path,
        caption: updated.name,
        createdAt: DateTime.now(),
      ));
    }
    await refreshAll();
    if (isOnline && isCrmConnected) {
      _pushSingleCustomer(updated);
    }
    return updated;
  }

  Future<void> _pushSingleCustomer(Customer c) async {
    final res = await crm.pushCustomer(c);
    if (res.success) {
      await db.upsertCustomer(c.copyWith(crmId: res.data ?? c.crmId, syncStatus: SyncStatus.synced));
      await db.addSyncLog('رفع عميل', 'success', 'تمت مزامنة العميل: ${c.name}');
    } else {
      await db.upsertCustomer(c.copyWith(syncStatus: SyncStatus.error));
    }
    await refreshAll();
  }

  Future<void> deleteCustomer(String id) async {
    await db.deleteCustomer(id);
    await refreshAll();
  }

  // ---- TICKETS ----
  Future<MaintenanceTicket> saveTicket(MaintenanceTicket ticket, {List<String> newImagePaths = const []}) async {
    final updated = ticket.copyWith(
      syncStatus: isCrmConnected ? SyncStatus.pending : (ticket.crmId != null ? SyncStatus.pending : SyncStatus.local),
      updatedAt: DateTime.now(),
    );
    await db.upsertTicket(updated);
    for (final path in newImagePaths) {
      await db.insertAttachment(AttachmentItem(
        id: _uuid.v4(),
        entityType: 'ticket',
        entityId: updated.id,
        filePath: path,
        caption: updated.title,
        createdAt: DateTime.now(),
      ));
    }
    await refreshAll();
    if (isOnline && isCrmConnected) {
      _pushSingleTicket(updated);
    }
    return updated;
  }

  Future<void> _pushSingleTicket(MaintenanceTicket t) async {
    String? contactCrmId;
    if (t.customerId != null) {
      final c = await db.getCustomerById(t.customerId!);
      contactCrmId = c?.crmId;
    }
    final res = await crm.pushTicket(t, contactCrmId: contactCrmId);
    if (res.success) {
      await db.upsertTicket(t.copyWith(crmId: res.data ?? t.crmId, syncStatus: SyncStatus.synced));
      await db.addSyncLog('رفع طلب صيانة', 'success', 'تمت مزامنة الطلب: ${t.title}');
    } else {
      await db.upsertTicket(t.copyWith(syncStatus: SyncStatus.error));
    }
    await refreshAll();
  }

  Future<void> deleteTicket(String id) async {
    await db.deleteTicket(id);
    await refreshAll();
  }

  // ---- REMINDERS ----
  Future<ReminderItem> saveReminder(ReminderItem item, {List<String> newImagePaths = const []}) async {
    final updated = item.copyWith(
      updatedAt: DateTime.now(),
      syncStatus: isCrmConnected ? SyncStatus.pending : SyncStatus.local,
    );
    await db.upsertReminder(updated);
    String? firstImage;
    for (final path in newImagePaths) {
      firstImage ??= path;
      await db.insertAttachment(AttachmentItem(
        id: _uuid.v4(),
        entityType: 'reminder',
        entityId: updated.id,
        filePath: path,
        caption: updated.title,
        createdAt: DateTime.now(),
      ));
    }
    final existing = await db.getAttachments(entityType: 'reminder', entityId: updated.id);
    final previewImg = firstImage ?? (existing.isNotEmpty ? existing.first.filePath : null);
    await notifications.scheduleReminder(updated, imagePath: previewImg);
    await refreshAll();
    return updated;
  }

  Future<void> toggleReminderCompleted(ReminderItem item) async {
    final updated = item.copyWith(isCompleted: !item.isCompleted, updatedAt: DateTime.now());
    await db.upsertReminder(updated);
    if (updated.isCompleted) {
      await notifications.cancelReminder(updated.notificationId);
    } else {
      final imgs = attachmentsFor('reminder', updated.id);
      await notifications.scheduleReminder(updated, imagePath: imgs.isNotEmpty ? imgs.first.filePath : null);
    }
    await refreshAll();
  }

  Future<void> deleteReminder(ReminderItem item) async {
    await notifications.cancelReminder(item.notificationId);
    await db.deleteReminder(item.id);
    await refreshAll();
  }

  // ---- NOTES ----
  Future<NoteItem> saveNote(NoteItem note, {List<String> newImagePaths = const []}) async {
    final updated = note.copyWith(updatedAt: DateTime.now());
    await db.upsertNote(updated);
    for (final path in newImagePaths) {
      await db.insertAttachment(AttachmentItem(
        id: _uuid.v4(),
        entityType: 'note',
        entityId: updated.id,
        filePath: path,
        caption: updated.title,
        createdAt: DateTime.now(),
      ));
    }
    await refreshAll();
    return updated;
  }

  Future<void> togglePinNote(NoteItem note) async {
    await db.upsertNote(note.copyWith(isPinned: !note.isPinned, updatedAt: DateTime.now()));
    await refreshAll();
  }

  Future<void> deleteNote(String id) async {
    await db.deleteNote(id);
    await refreshAll();
  }

  // ---- ATTACHMENTS ----
  Future<void> addAttachment({
    required String entityType,
    required String entityId,
    required String filePath,
    String caption = '',
  }) async {
    await db.insertAttachment(AttachmentItem(
      id: _uuid.v4(),
      entityType: entityType,
      entityId: entityId,
      filePath: filePath,
      caption: caption,
      createdAt: DateTime.now(),
    ));
    await refreshAll();
  }

  Future<void> deleteAttachment(AttachmentItem item) async {
    await db.deleteAttachment(item.id);
    await media.deleteLocalFile(item.filePath);
    await refreshAll();
  }

  // ---- CRM AUTH & SYNC ----
  Future<CrmResult<bool>> connectCrm({
    required String url,
    required String username,
    required String accessKey,
  }) async {
    crm.baseUrl = url.trim();
    final res = await crm.login(username: username.trim(), accessKey: accessKey.trim());
    if (res.success) {
      crmUrl = url.trim();
      crmUsername = username.trim();
      crmAccessKey = accessKey.trim();
      isCrmConnected = true;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('crm_url', crmUrl);
      await prefs.setString('crm_username', crmUsername);
      await prefs.setString('crm_access_key', crmAccessKey);
      await db.addSyncLog('تسجيل الدخول', 'success', 'تم ربط حساب $crmUsername بـ Kabbani CRM');
      await refreshAll();
      return CrmResult(success: true, data: true, message: res.message);
    } else {
      await db.addSyncLog('تسجيل الدخول', 'error', res.message);
      await refreshAll();
      return CrmResult(success: false, data: false, message: res.message);
    }
  }

  Future<void> disconnectCrm() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('crm_access_key');
    crmAccessKey = '';
    crm.sessionName = null;
    crm.userId = null;
    isCrmConnected = false;
    await db.addSyncLog('فصل الحساب', 'info', 'تم فصل الربط مع Kabbani CRM');
    await refreshAll();
  }

  Future<CrmResult<String>> syncWithCrm({bool silent = false}) async {
    if (isSyncing) return CrmResult(success: false, message: 'المزامنة جارية بالفعل...');
    if (!isOnline) {
      return CrmResult(success: false, message: 'أنت الآن بدون إنترنت — سيتم المزامنة فور عودة الاتصال.');
    }
    if (crmUsername.isEmpty || crmAccessKey.isEmpty) {
      return CrmResult(success: false, message: 'يرجى ربط حساب الـ CRM أولاً من صفحة الإعدادات.');
    }

    isSyncing = true;
    notifyListeners();

    int pushed = 0;
    int pulled = 0;
    final notesLog = <String>[];

    try {
      if (!isCrmConnected || crm.sessionName == null) {
        final loginRes = await crm.login(username: crmUsername, accessKey: crmAccessKey);
        if (!loginRes.success) {
          isCrmConnected = false;
          await db.addSyncLog('مزامنة', 'error', loginRes.message);
          return CrmResult(success: false, message: loginRes.message);
        }
        isCrmConnected = true;
      }

      // 1. Push pending customers
      final pendingCustomers = await db.getPendingCustomers();
      for (final c in pendingCustomers) {
        final res = await crm.pushCustomer(c);
        if (res.success) {
          await db.upsertCustomer(c.copyWith(crmId: res.data ?? c.crmId, syncStatus: SyncStatus.synced));
          pushed++;
        } else {
          await db.upsertCustomer(c.copyWith(syncStatus: SyncStatus.error));
        }
      }

      // 2. Push pending tickets
      final pendingTickets = await db.getPendingTickets();
      for (final t in pendingTickets) {
        String? contactCrmId;
        if (t.customerId != null) {
          final c = await db.getCustomerById(t.customerId!);
          contactCrmId = c?.crmId;
        }
        final res = await crm.pushTicket(t, contactCrmId: contactCrmId);
        if (res.success) {
          await db.upsertTicket(t.copyWith(crmId: res.data ?? t.crmId, syncStatus: SyncStatus.synced));
          pushed++;
        } else {
          await db.upsertTicket(t.copyWith(syncStatus: SyncStatus.error));
        }
      }

      // 3. Pull contacts from CRM
      final cRes = await crm.fetchCustomers(limit: 100);
      if (cRes.success && cRes.data != null) {
        for (final remote in cRes.data!) {
          if (remote.crmId == null) continue;
          final existing = await db.getCustomerByCrmId(remote.crmId!);
          if (existing == null) {
            await db.upsertCustomer(remote);
            pulled++;
          } else if (existing.syncStatus == SyncStatus.synced) {
            await db.upsertCustomer(remote.copyWith(id: existing.id));
          }
        }
      } else {
        notesLog.add('العملاء: ${cRes.message}');
      }

      // 4. Pull tickets from CRM
      final tRes = await crm.fetchTickets(limit: 100);
      if (tRes.success && tRes.data != null) {
        for (final remote in tRes.data!) {
          if (remote.crmId == null) continue;
          final existing = await db.getTicketByCrmId(remote.crmId!);
          if (existing == null) {
            await db.upsertTicket(remote);
            pulled++;
          } else if (existing.syncStatus == SyncStatus.synced) {
            await db.upsertTicket(remote.copyWith(id: existing.id));
          }
        }
      } else {
        notesLog.add('طلبات الصيانة: ${tRes.message}');
      }

      lastSyncTime = DateTime.now();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_sync_time', lastSyncTime!.toIso8601String());

      final summary = 'تم رفع $pushed سجل وجلب $pulled سجل جديد من الـ CRM'
          '${notesLog.isNotEmpty ? ' (${notesLog.join(' | ')})' : ''}';
      lastSyncMessage = summary;
      await db.addSyncLog('مزامنة كاملة', 'success', summary);
      return CrmResult(success: true, data: summary, message: summary);
    } catch (e) {
      final msg = 'تعذر إتمام المزامنة: $e';
      lastSyncMessage = msg;
      await db.addSyncLog('مزامنة كاملة', 'error', msg);
      return CrmResult(success: false, message: msg);
    } finally {
      isSyncing = false;
      await refreshAll();
    }
  }
}
