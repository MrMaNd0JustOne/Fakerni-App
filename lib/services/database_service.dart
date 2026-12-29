import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._();
  DatabaseService._();

  Database? _db;
  static const _uuid = Uuid();

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'fakerni_offline.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE customers (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        phone TEXT NOT NULL,
        secondary_phone TEXT DEFAULT '',
        address TEXT DEFAULT '',
        area TEXT DEFAULT '',
        branch TEXT DEFAULT '',
        notes TEXT DEFAULT '',
        crm_id TEXT,
        sync_status TEXT DEFAULT 'pending',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_deleted INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE tickets (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        customer_id TEXT,
        customer_name TEXT DEFAULT '',
        invoice_number TEXT DEFAULT '',
        product_name TEXT DEFAULT '',
        issue_description TEXT DEFAULT '',
        status TEXT DEFAULT 'open',
        priority TEXT DEFAULT 'normal',
        scheduled_date TEXT,
        technician_notes TEXT DEFAULT '',
        crm_id TEXT,
        sync_status TEXT DEFAULT 'pending',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_deleted INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE reminders (
        id TEXT PRIMARY KEY,
        notification_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT DEFAULT '',
        remind_at TEXT NOT NULL,
        lead_minutes INTEGER DEFAULT 15,
        category TEXT DEFAULT 'followup',
        customer_id TEXT,
        ticket_id TEXT,
        linked_name TEXT DEFAULT '',
        is_completed INTEGER DEFAULT 0,
        crm_id TEXT,
        sync_status TEXT DEFAULT 'pending',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_deleted INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE notes (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        content TEXT DEFAULT '',
        category TEXT DEFAULT 'عام',
        color_index INTEGER DEFAULT 0,
        is_pinned INTEGER DEFAULT 0,
        customer_id TEXT,
        linked_name TEXT DEFAULT '',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        is_deleted INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE attachments (
        id TEXT PRIMARY KEY,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        file_path TEXT NOT NULL,
        caption TEXT DEFAULT '',
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_logs (
        id TEXT PRIMARY KEY,
        action TEXT NOT NULL,
        status TEXT NOT NULL,
        message TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await _seedWelcomeData(db);
  }

  Future<void> _seedWelcomeData(Database db) async {
    final now = DateTime.now();
    final c1Id = _uuid.v4();
    final c2Id = _uuid.v4();
    final t1Id = _uuid.v4();
    final r1Id = _uuid.v4();
    final n1Id = _uuid.v4();

    await db.insert('customers', Customer(
      id: c1Id,
      name: 'أحمد محمود (مثال تجريبي)',
      phone: '01001234567',
      address: 'مدينة نصر - شارع عباس العقاد عمارة 14',
      area: 'القاهرة',
      branch: 'فرع مدينة نصر',
      notes: 'يفضّل التواصل بعد الساعة 2 ظهراً. يمكنك تعديل أو حذف هذا المثال.',
      syncStatus: SyncStatus.local,
      createdAt: now,
      updatedAt: now,
    ).toMap());

    await db.insert('customers', Customer(
      id: c2Id,
      name: 'سارة علي (مثال تجريبي)',
      phone: '01119876543',
      address: 'الشيخ زايد - كمبوند بالم هيلز',
      area: 'الجيزة',
      branch: 'فرع 6 أكتوبر',
      notes: 'عميلة طلب صيانة ركنة مودرن.',
      syncStatus: SyncStatus.local,
      createdAt: now.subtract(const Duration(hours: 2)),
      updatedAt: now.subtract(const Duration(hours: 2)),
    ).toMap());

    await db.insert('tickets', MaintenanceTicket(
      id: t1Id,
      title: 'ضبط مفصلة ضلفة دولاب غرفة النوم',
      customerId: c1Id,
      customerName: 'أحمد محمود (مثال تجريبي)',
      invoiceNumber: 'INV-2026-1042',
      productName: 'غرفة نوم كلاسيك',
      issueDescription: 'الضلفة اليمنى تحتاج ضبط مفصلات ومقبض بديل.',
      status: TicketStatus.scheduled,
      priority: TicketPriority.high,
      scheduledDate: now.add(const Duration(hours: 4)),
      technicianNotes: 'مطلوب مفصلتين سوفت كلوز.',
      syncStatus: SyncStatus.local,
      createdAt: now,
      updatedAt: now,
    ).toMap());

    await db.insert('reminders', ReminderItem(
      id: r1Id,
      notificationId: 1001,
      title: 'متابعة مع العميل أحمد محمود بخصوص الصيانة',
      description: 'التأكد من جاهزية الفني وتأكيد الموعد مع العميل وإرسال سكرين شوت الفاتورة.',
      remindAt: now.add(const Duration(hours: 3)),
      leadMinutes: 15,
      category: 'maintenance',
      customerId: c1Id,
      ticketId: t1Id,
      linkedName: 'أحمد محمود (مثال تجريبي)',
      syncStatus: SyncStatus.local,
      createdAt: now,
      updatedAt: now,
    ).toMap());

    await db.insert('notes', NoteItem(
      id: n1Id,
      title: 'أهلاً بك في تطبيق فكرني',
      content:
          '• احفظ كل بيانات العملاء وطلبات الصيانة والسكرين شوت حتى بدون إنترنت.\n'
          '• شارك أي صورة أو سكرين شوت مباشرة من المعرض أو واتساب إلى "فكرني".\n'
          '• أضف موعد لكل عميل أو طلب صيانة وسيصلك إشعار تذكير تلقائي مع الصورة.\n'
          '• اربط حسابك بـ Kabbani CRM من صفحة الإعدادات باستخدام اسم المستخدم و Access Key.',
      category: 'عام',
      colorIndex: 1,
      isPinned: true,
      createdAt: now,
      updatedAt: now,
    ).toMap());
  }

  // ---- CUSTOMERS ----
  Future<List<Customer>> getCustomers({String query = ''}) async {
    final db = await database;
    List<Map<String, dynamic>> rows;
    if (query.trim().isEmpty) {
      rows = await db.query(
        'customers',
        where: 'is_deleted = 0',
        orderBy: 'updated_at DESC',
      );
    } else {
      final q = '%${query.trim()}%';
      rows = await db.query(
        'customers',
        where: 'is_deleted = 0 AND (name LIKE ? OR phone LIKE ? OR area LIKE ? OR branch LIKE ?)',
        whereArgs: [q, q, q, q],
        orderBy: 'updated_at DESC',
      );
    }
    return rows.map(Customer.fromMap).toList();
  }

  Future<Customer?> getCustomerById(String id) async {
    final db = await database;
    final rows = await db.query('customers', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Customer.fromMap(rows.first);
  }

  Future<Customer?> getCustomerByCrmId(String crmId) async {
    final db = await database;
    final rows = await db.query('customers', where: 'crm_id = ?', whereArgs: [crmId], limit: 1);
    if (rows.isEmpty) return null;
    return Customer.fromMap(rows.first);
  }

  Future<void> upsertCustomer(Customer customer) async {
    final db = await database;
    await db.insert('customers', customer.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteCustomer(String id) async {
    final db = await database;
    await db.update(
      'customers',
      {'is_deleted': 1, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---- TICKETS ----
  Future<List<MaintenanceTicket>> getTickets({String? status, String? customerId, String query = ''}) async {
    final db = await database;
    final whereParts = <String>['is_deleted = 0'];
    final args = <dynamic>[];
    if (status != null && status.isNotEmpty && status != 'all') {
      whereParts.add('status = ?');
      args.add(status);
    }
    if (customerId != null && customerId.isNotEmpty) {
      whereParts.add('customer_id = ?');
      args.add(customerId);
    }
    if (query.trim().isNotEmpty) {
      final q = '%${query.trim()}%';
      whereParts.add('(title LIKE ? OR customer_name LIKE ? OR invoice_number LIKE ? OR product_name LIKE ?)');
      args.addAll([q, q, q, q]);
    }
    final rows = await db.query(
      'tickets',
      where: whereParts.join(' AND '),
      whereArgs: args,
      orderBy: 'updated_at DESC',
    );
    return rows.map(MaintenanceTicket.fromMap).toList();
  }

  Future<MaintenanceTicket?> getTicketByCrmId(String crmId) async {
    final db = await database;
    final rows = await db.query('tickets', where: 'crm_id = ?', whereArgs: [crmId], limit: 1);
    if (rows.isEmpty) return null;
    return MaintenanceTicket.fromMap(rows.first);
  }

  Future<void> upsertTicket(MaintenanceTicket ticket) async {
    final db = await database;
    await db.insert('tickets', ticket.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteTicket(String id) async {
    final db = await database;
    await db.update(
      'tickets',
      {'is_deleted': 1, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---- REMINDERS ----
  Future<List<ReminderItem>> getReminders({String? customerId, String? ticketId, bool includeCompleted = true}) async {
    final db = await database;
    final whereParts = <String>['is_deleted = 0'];
    final args = <dynamic>[];
    if (customerId != null && customerId.isNotEmpty) {
      whereParts.add('customer_id = ?');
      args.add(customerId);
    }
    if (ticketId != null && ticketId.isNotEmpty) {
      whereParts.add('ticket_id = ?');
      args.add(ticketId);
    }
    if (!includeCompleted) {
      whereParts.add('is_completed = 0');
    }
    final rows = await db.query(
      'reminders',
      where: whereParts.join(' AND '),
      whereArgs: args,
      orderBy: 'is_completed ASC, remind_at ASC',
    );
    return rows.map(ReminderItem.fromMap).toList();
  }

  Future<ReminderItem?> getReminderByCrmId(String crmId) async {
    final db = await database;
    final rows = await db.query('reminders', where: 'crm_id = ?', whereArgs: [crmId], limit: 1);
    if (rows.isEmpty) return null;
    return ReminderItem.fromMap(rows.first);
  }

  Future<void> upsertReminder(ReminderItem item) async {
    final db = await database;
    await db.insert('reminders', item.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteReminder(String id) async {
    final db = await database;
    await db.update(
      'reminders',
      {'is_deleted': 1, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---- NOTES ----
  Future<List<NoteItem>> getNotes({String? category, String? customerId, String query = ''}) async {
    final db = await database;
    final whereParts = <String>['is_deleted = 0'];
    final args = <dynamic>[];
    if (category != null && category.isNotEmpty && category != 'الكل') {
      whereParts.add('category = ?');
      args.add(category);
    }
    if (customerId != null && customerId.isNotEmpty) {
      whereParts.add('customer_id = ?');
      args.add(customerId);
    }
    if (query.trim().isNotEmpty) {
      final q = '%${query.trim()}%';
      whereParts.add('(title LIKE ? OR content LIKE ? OR linked_name LIKE ?)');
      args.addAll([q, q, q]);
    }
    final rows = await db.query(
      'notes',
      where: whereParts.join(' AND '),
      whereArgs: args,
      orderBy: 'is_pinned DESC, updated_at DESC',
    );
    return rows.map(NoteItem.fromMap).toList();
  }

  Future<void> upsertNote(NoteItem note) async {
    final db = await database;
    await db.insert('notes', note.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteNote(String id) async {
    final db = await database;
    await db.update(
      'notes',
      {'is_deleted': 1, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---- ATTACHMENTS (Screenshots & Photos) ----
  Future<List<AttachmentItem>> getAttachments({String? entityType, String? entityId}) async {
    final db = await database;
    final whereParts = <String>[];
    final args = <dynamic>[];
    if (entityType != null && entityType.isNotEmpty) {
      whereParts.add('entity_type = ?');
      args.add(entityType);
    }
    if (entityId != null && entityId.isNotEmpty) {
      whereParts.add('entity_id = ?');
      args.add(entityId);
    }
    final rows = await db.query(
      'attachments',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'created_at DESC',
    );
    return rows.map(AttachmentItem.fromMap).toList();
  }

  Future<void> insertAttachment(AttachmentItem item) async {
    final db = await database;
    await db.insert('attachments', item.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteAttachment(String id) async {
    final db = await database;
    await db.delete('attachments', where: 'id = ?', whereArgs: [id]);
  }

  // ---- SYNC HELPERS ----
  Future<List<Customer>> getPendingCustomers() async {
    final db = await database;
    final rows = await db.query(
      'customers',
      where: "is_deleted = 0 AND (sync_status = 'pending' OR sync_status = 'error')",
    );
    return rows.map(Customer.fromMap).toList();
  }

  Future<List<MaintenanceTicket>> getPendingTickets() async {
    final db = await database;
    final rows = await db.query(
      'tickets',
      where: "is_deleted = 0 AND (sync_status = 'pending' OR sync_status = 'error')",
    );
    return rows.map(MaintenanceTicket.fromMap).toList();
  }

  Future<List<ReminderItem>> getPendingReminders() async {
    final db = await database;
    final rows = await db.query(
      'reminders',
      where: "is_deleted = 0 AND (sync_status = 'pending' OR sync_status = 'error')",
    );
    return rows.map(ReminderItem.fromMap).toList();
  }

  Future<int> getPendingCount() async {
    final db = await database;
    final c = Sqflite.firstIntValue(await db.rawQuery(
          "SELECT COUNT(*) FROM customers WHERE is_deleted = 0 AND (sync_status = 'pending' OR sync_status = 'error')",
        )) ??
        0;
    final t = Sqflite.firstIntValue(await db.rawQuery(
          "SELECT COUNT(*) FROM tickets WHERE is_deleted = 0 AND (sync_status = 'pending' OR sync_status = 'error')",
        )) ??
        0;
    final r = Sqflite.firstIntValue(await db.rawQuery(
          "SELECT COUNT(*) FROM reminders WHERE is_deleted = 0 AND (sync_status = 'pending' OR sync_status = 'error')",
        )) ??
        0;
    return c + t + r;
  }

  Future<void> addSyncLog(String action, String status, String message) async {
    final db = await database;
    await db.insert('sync_logs', {
      'id': _uuid.v4(),
      'action': action,
      'status': status,
      'message': message,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getSyncLogs({int limit = 20}) async {
    final db = await database;
    return db.query('sync_logs', orderBy: 'created_at DESC', limit: limit);
  }

  // ---- BACKUP EXPORT JSON ----
  Future<String> exportBackupJson() async {
    final customers = await getCustomers();
    final tickets = await getTickets();
    final reminders = await getReminders();
    final notes = await getNotes();
    final attachments = await getAttachments();
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'فكرني - Kabbani Furniture',
      'exported_at': DateTime.now().toIso8601String(),
      'customers': customers.map((e) => e.toMap()).toList(),
      'tickets': tickets.map((e) => e.toMap()).toList(),
      'reminders': reminders.map((e) => e.toMap()).toList(),
      'notes': notes.map((e) => e.toMap()).toList(),
      'attachments_count': attachments.length,
    });
  }
}
