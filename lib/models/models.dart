class SyncStatus {
  static const String local = 'local';
  static const String pending = 'pending';
  static const String synced = 'synced';
  static const String error = 'error';

  static String label(String status) {
    switch (status) {
      case synced:
        return 'متزامن مع الـ CRM';
      case pending:
        return 'في انتظار المزامنة';
      case error:
        return 'فشل المزامنة';
      default:
        return 'محفوظ محلياً';
    }
  }
}

class Customer {
  final String id;
  final String name;
  final String phone;
  final String secondaryPhone;
  final String address;
  final String area;
  final String branch;
  final String notes;
  final String? crmId;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;

  Customer({
    required this.id,
    required this.name,
    required this.phone,
    this.secondaryPhone = '',
    this.address = '',
    this.area = '',
    this.branch = '',
    this.notes = '',
    this.crmId,
    this.syncStatus = SyncStatus.pending,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
  });

  Customer copyWith({
    String? id,
    String? name,
    String? phone,
    String? secondaryPhone,
    String? address,
    String? area,
    String? branch,
    String? notes,
    String? crmId,
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      secondaryPhone: secondaryPhone ?? this.secondaryPhone,
      address: address ?? this.address,
      area: area ?? this.area,
      branch: branch ?? this.branch,
      notes: notes ?? this.notes,
      crmId: crmId ?? this.crmId,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'secondary_phone': secondaryPhone,
        'address': address,
        'area': area,
        'branch': branch,
        'notes': notes,
        'crm_id': crmId,
        'sync_status': syncStatus,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'is_deleted': isDeleted ? 1 : 0,
      };

  factory Customer.fromMap(Map<String, dynamic> map) => Customer(
        id: map['id'] as String,
        name: map['name'] as String? ?? '',
        phone: map['phone'] as String? ?? '',
        secondaryPhone: map['secondary_phone'] as String? ?? '',
        address: map['address'] as String? ?? '',
        area: map['area'] as String? ?? '',
        branch: map['branch'] as String? ?? '',
        notes: map['notes'] as String? ?? '',
        crmId: map['crm_id'] as String?,
        syncStatus: map['sync_status'] as String? ?? SyncStatus.local,
        createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? DateTime.now(),
        isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      );
}

class TicketStatus {
  static const String open = 'open';
  static const String review = 'review';
  static const String scheduled = 'scheduled';
  static const String inProgress = 'in_progress';
  static const String done = 'done';
  static const String cancelled = 'cancelled';

  static const List<String> all = [open, review, scheduled, inProgress, done, cancelled];

  static String label(String status) {
    switch (status) {
      case open:
        return 'جديد';
      case review:
        return 'قيد المراجعة';
      case scheduled:
        return 'تم تحديد موعد';
      case inProgress:
        return 'جاري التنفيذ';
      case done:
        return 'مكتمل';
      case cancelled:
        return 'ملغي';
      default:
        return 'جديد';
    }
  }

  static String toVtiger(String status) {
    switch (status) {
      case open:
        return 'Open';
      case review:
        return 'Wait For Response';
      case scheduled:
        return 'Wait For Response';
      case inProgress:
        return 'In Progress';
      case done:
        return 'Closed';
      case cancelled:
        return 'Closed';
      default:
        return 'Open';
    }
  }

  static String fromVtiger(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'closed':
        return done;
      case 'in progress':
        return inProgress;
      case 'wait for response':
        return review;
      default:
        return open;
    }
  }
}

class TicketPriority {
  static const String urgent = 'urgent';
  static const String high = 'high';
  static const String normal = 'normal';
  static const String low = 'low';

  static const List<String> all = [urgent, high, normal, low];

  static String label(String p) {
    switch (p) {
      case urgent:
        return 'عاجل';
      case high:
        return 'مرتفع';
      case normal:
        return 'متوسط';
      case low:
        return 'منخفض';
      default:
        return 'متوسط';
    }
  }

  static String toVtiger(String p) {
    switch (p) {
      case urgent:
        return 'Urgent';
      case high:
        return 'High';
      case normal:
        return 'Normal';
      case low:
        return 'Low';
      default:
        return 'Normal';
    }
  }

  static String fromVtiger(String? p) {
    switch ((p ?? '').toLowerCase()) {
      case 'urgent':
        return urgent;
      case 'high':
        return high;
      case 'low':
        return low;
      default:
        return normal;
    }
  }
}

class MaintenanceTicket {
  final String id;
  final String title;
  final String? customerId;
  final String customerName;
  final String invoiceNumber;
  final String productName;
  final String issueDescription;
  final String status;
  final String priority;
  final DateTime? scheduledDate;
  final String technicianNotes;
  final String? crmId;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;

  MaintenanceTicket({
    required this.id,
    required this.title,
    this.customerId,
    this.customerName = '',
    this.invoiceNumber = '',
    this.productName = '',
    this.issueDescription = '',
    this.status = TicketStatus.open,
    this.priority = TicketPriority.normal,
    this.scheduledDate,
    this.technicianNotes = '',
    this.crmId,
    this.syncStatus = SyncStatus.pending,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
  });

  MaintenanceTicket copyWith({
    String? id,
    String? title,
    String? customerId,
    String? customerName,
    String? invoiceNumber,
    String? productName,
    String? issueDescription,
    String? status,
    String? priority,
    DateTime? scheduledDate,
    bool clearScheduledDate = false,
    String? technicianNotes,
    String? crmId,
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
  }) {
    return MaintenanceTicket(
      id: id ?? this.id,
      title: title ?? this.title,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      productName: productName ?? this.productName,
      issueDescription: issueDescription ?? this.issueDescription,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      scheduledDate: clearScheduledDate ? null : (scheduledDate ?? this.scheduledDate),
      technicianNotes: technicianNotes ?? this.technicianNotes,
      crmId: crmId ?? this.crmId,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'customer_id': customerId,
        'customer_name': customerName,
        'invoice_number': invoiceNumber,
        'product_name': productName,
        'issue_description': issueDescription,
        'status': status,
        'priority': priority,
        'scheduled_date': scheduledDate?.toIso8601String(),
        'technician_notes': technicianNotes,
        'crm_id': crmId,
        'sync_status': syncStatus,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'is_deleted': isDeleted ? 1 : 0,
      };

  factory MaintenanceTicket.fromMap(Map<String, dynamic> map) => MaintenanceTicket(
        id: map['id'] as String,
        title: map['title'] as String? ?? '',
        customerId: map['customer_id'] as String?,
        customerName: map['customer_name'] as String? ?? '',
        invoiceNumber: map['invoice_number'] as String? ?? '',
        productName: map['product_name'] as String? ?? '',
        issueDescription: map['issue_description'] as String? ?? '',
        status: map['status'] as String? ?? TicketStatus.open,
        priority: map['priority'] as String? ?? TicketPriority.normal,
        scheduledDate: map['scheduled_date'] != null
            ? DateTime.tryParse(map['scheduled_date'] as String)
            : null,
        technicianNotes: map['technician_notes'] as String? ?? '',
        crmId: map['crm_id'] as String?,
        syncStatus: map['sync_status'] as String? ?? SyncStatus.local,
        createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? DateTime.now(),
        isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      );
}

class ReminderItem {
  final String id;
  final int notificationId;
  final String title;
  final String description;
  final DateTime remindAt;
  final int leadMinutes; // 0 = at time, 15, 30, 60, 1440
  final String category; // customer, maintenance, followup, personal
  final String? customerId;
  final String? ticketId;
  final String linkedName;
  final bool isCompleted;
  final String? crmId;
  final String syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;

  ReminderItem({
    required this.id,
    required this.notificationId,
    required this.title,
    this.description = '',
    required this.remindAt,
    this.leadMinutes = 15,
    this.category = 'followup',
    this.customerId,
    this.ticketId,
    this.linkedName = '',
    this.isCompleted = false,
    this.crmId,
    this.syncStatus = SyncStatus.pending,
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
  });

  static String categoryLabel(String cat) {
    switch (cat) {
      case 'customer':
        return 'موعد عميل';
      case 'maintenance':
        return 'موعد صيانة';
      case 'followup':
        return 'متابعة';
      case 'personal':
        return 'شخصي';
      default:
        return 'تذكير';
    }
  }

  static String leadLabel(int minutes) {
    switch (minutes) {
      case 0:
        return 'في نفس الموعد';
      case 15:
        return 'قبل 15 دقيقة';
      case 30:
        return 'قبل 30 دقيقة';
      case 60:
        return 'قبل ساعة';
      case 120:
        return 'قبل ساعتين';
      case 1440:
        return 'قبل يوم';
      default:
        return 'قبل $minutes دقيقة';
    }
  }

  bool get isOverdue => !isCompleted && remindAt.isBefore(DateTime.now());

  ReminderItem copyWith({
    String? id,
    int? notificationId,
    String? title,
    String? description,
    DateTime? remindAt,
    int? leadMinutes,
    String? category,
    String? customerId,
    String? ticketId,
    String? linkedName,
    bool? isCompleted,
    String? crmId,
    String? syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
  }) {
    return ReminderItem(
      id: id ?? this.id,
      notificationId: notificationId ?? this.notificationId,
      title: title ?? this.title,
      description: description ?? this.description,
      remindAt: remindAt ?? this.remindAt,
      leadMinutes: leadMinutes ?? this.leadMinutes,
      category: category ?? this.category,
      customerId: customerId ?? this.customerId,
      ticketId: ticketId ?? this.ticketId,
      linkedName: linkedName ?? this.linkedName,
      isCompleted: isCompleted ?? this.isCompleted,
      crmId: crmId ?? this.crmId,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'notification_id': notificationId,
        'title': title,
        'description': description,
        'remind_at': remindAt.toIso8601String(),
        'lead_minutes': leadMinutes,
        'category': category,
        'customer_id': customerId,
        'ticket_id': ticketId,
        'linked_name': linkedName,
        'is_completed': isCompleted ? 1 : 0,
        'crm_id': crmId,
        'sync_status': syncStatus,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'is_deleted': isDeleted ? 1 : 0,
      };

  factory ReminderItem.fromMap(Map<String, dynamic> map) => ReminderItem(
        id: map['id'] as String,
        notificationId: map['notification_id'] as int? ?? DateTime.now().millisecondsSinceEpoch % 100000,
        title: map['title'] as String? ?? '',
        description: map['description'] as String? ?? '',
        remindAt: DateTime.tryParse(map['remind_at'] as String? ?? '') ?? DateTime.now(),
        leadMinutes: map['lead_minutes'] as int? ?? 15,
        category: map['category'] as String? ?? 'followup',
        customerId: map['customer_id'] as String?,
        ticketId: map['ticket_id'] as String?,
        linkedName: map['linked_name'] as String? ?? '',
        isCompleted: (map['is_completed'] as int? ?? 0) == 1,
        crmId: map['crm_id'] as String?,
        syncStatus: map['sync_status'] as String? ?? SyncStatus.local,
        createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? DateTime.now(),
        isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      );
}

class NoteItem {
  final String id;
  final String title;
  final String content;
  final String category;
  final int colorIndex;
  final bool isPinned;
  final String? customerId;
  final String linkedName;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;

  NoteItem({
    required this.id,
    required this.title,
    this.content = '',
    this.category = 'عام',
    this.colorIndex = 0,
    this.isPinned = false,
    this.customerId,
    this.linkedName = '',
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
  });

  static const List<String> categories = [
    'عام',
    'عملاء',
    'صيانة',
    'شغل',
    'أفكار',
    'شخصي',
  ];

  NoteItem copyWith({
    String? id,
    String? title,
    String? content,
    String? category,
    int? colorIndex,
    bool? isPinned,
    String? customerId,
    String? linkedName,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
  }) {
    return NoteItem(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      category: category ?? this.category,
      colorIndex: colorIndex ?? this.colorIndex,
      isPinned: isPinned ?? this.isPinned,
      customerId: customerId ?? this.customerId,
      linkedName: linkedName ?? this.linkedName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'content': content,
        'category': category,
        'color_index': colorIndex,
        'is_pinned': isPinned ? 1 : 0,
        'customer_id': customerId,
        'linked_name': linkedName,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'is_deleted': isDeleted ? 1 : 0,
      };

  factory NoteItem.fromMap(Map<String, dynamic> map) => NoteItem(
        id: map['id'] as String,
        title: map['title'] as String? ?? '',
        content: map['content'] as String? ?? '',
        category: map['category'] as String? ?? 'عام',
        colorIndex: map['color_index'] as int? ?? 0,
        isPinned: (map['is_pinned'] as int? ?? 0) == 1,
        customerId: map['customer_id'] as String?,
        linkedName: map['linked_name'] as String? ?? '',
        createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ?? DateTime.now(),
        isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      );
}

class AttachmentItem {
  final String id;
  final String entityType; // customer, ticket, reminder, note, gallery
  final String entityId;
  final String filePath;
  final String caption;
  final DateTime createdAt;

  AttachmentItem({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.filePath,
    this.caption = '',
    required this.createdAt,
  });

  static String entityLabel(String t) {
    switch (t) {
      case 'customer':
        return 'عميل';
      case 'ticket':
        return 'طلب صيانة';
      case 'reminder':
        return 'موعد / تذكير';
      case 'note':
        return 'ملاحظة';
      default:
        return 'سكرين شوت';
    }
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'entity_type': entityType,
        'entity_id': entityId,
        'file_path': filePath,
        'caption': caption,
        'created_at': createdAt.toIso8601String(),
      };

  factory AttachmentItem.fromMap(Map<String, dynamic> map) => AttachmentItem(
        id: map['id'] as String,
        entityType: map['entity_type'] as String? ?? 'gallery',
        entityId: map['entity_id'] as String? ?? '',
        filePath: map['file_path'] as String? ?? '',
        caption: map['caption'] as String? ?? '',
        createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
      );
}
