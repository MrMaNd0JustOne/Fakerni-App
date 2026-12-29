import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import '../models/models.dart';

class CrmResult<T> {
  final bool success;
  final T? data;
  final String message;

  CrmResult({required this.success, this.data, this.message = ''});
}

/// Official Vtiger CRM 7.3.0 Webservice API Client for Kabbani Furniture CRM.
class CrmService {
  static const String defaultBaseUrl = 'https://crm.kabbanifurniture.com';

  String baseUrl;
  String? sessionName;
  String? userId;
  String? userDisplayName;

  CrmService({this.baseUrl = defaultBaseUrl});

  String get _endpoint {
    var clean = baseUrl.trim();
    if (clean.endsWith('/')) clean = clean.substring(0, clean.length - 1);
    if (clean.endsWith('/index.php')) clean = clean.substring(0, clean.length - '/index.php'.length);
    return '$clean/webservice.php';
  }

  String _md5(String input) => md5.convert(utf8.encode(input)).toString();

  Future<CrmResult<String>> getChallenge(String username) async {
    try {
      final uri = Uri.parse('$_endpoint?operation=getchallenge&username=${Uri.encodeQueryComponent(username)}');
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) {
        return CrmResult(success: false, message: 'تعذر الوصول لسيرفر الـ CRM (HTTP ${res.statusCode})');
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (body['success'] == true && body['result'] is Map) {
        final token = body['result']['token'] as String?;
        if (token != null && token.isNotEmpty) {
          return CrmResult(success: true, data: token);
        }
      }
      final err = body['error'] is Map ? (body['error']['message'] ?? 'خطأ غير معروف') : 'استجابة غير متوقعة';
      return CrmResult(success: false, message: err.toString());
    } catch (e) {
      return CrmResult(success: false, message: 'لا يوجد اتصال بسيرفر الـ CRM. تأكد من الإنترنت.');
    }
  }

  Future<CrmResult<Map<String, dynamic>>> login({
    required String username,
    required String accessKey,
  }) async {
    final challenge = await getChallenge(username.trim());
    if (!challenge.success || challenge.data == null) {
      return CrmResult(success: false, message: challenge.message);
    }

    try {
      final hashed = _md5('${challenge.data}${accessKey.trim()}');
      final res = await http.post(
        Uri.parse(_endpoint),
        body: {
          'operation': 'login',
          'username': username.trim(),
          'accessKey': hashed,
        },
      ).timeout(const Duration(seconds: 15));

      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (body['success'] == true && body['result'] is Map) {
        final result = body['result'] as Map<String, dynamic>;
        sessionName = result['sessionName']?.toString();
        userId = result['userId']?.toString();
        userDisplayName = username.trim();
        return CrmResult(success: true, data: result, message: 'تم الاتصال بنجاح بـ Kabbani CRM');
      }
      final errMsg = body['error'] is Map ? (body['error']['message']?.toString() ?? '') : '';
      if (errMsg.toLowerCase().contains('invalid') || errMsg.toLowerCase().contains('authentication')) {
        return CrmResult(
          success: false,
          message: 'بيانات الدخول غير صحيحة. تأكد من اسم المستخدم ومفتاح Access Key من إعدادات حسابك في الـ CRM.',
        );
      }
      return CrmResult(success: false, message: errMsg.isEmpty ? 'فشل تسجيل الدخول إلى الـ CRM' : errMsg);
    } catch (_) {
      return CrmResult(success: false, message: 'حدث خطأ أثناء الاتصال بـ Kabbani CRM.');
    }
  }

  Future<CrmResult<List<Map<String, dynamic>>>> query(String vtigerQuery) async {
    if (sessionName == null) {
      return CrmResult(success: false, message: 'غير متصل بالـ CRM');
    }
    try {
      final uri = Uri.parse(
        '$_endpoint?operation=query&sessionName=${Uri.encodeQueryComponent(sessionName!)}&query=${Uri.encodeQueryComponent(vtigerQuery)}',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 20));
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (body['success'] == true && body['result'] is List) {
        final list = (body['result'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        return CrmResult(success: true, data: list);
      }
      final err = body['error'] is Map ? (body['error']['message']?.toString() ?? 'فشل الاستعلام') : 'فشل الاستعلام';
      return CrmResult(success: false, message: err);
    } catch (_) {
      return CrmResult(success: false, message: 'خطأ في جلب البيانات من الـ CRM');
    }
  }

  Future<CrmResult<Map<String, dynamic>>> createRecord(String elementType, Map<String, dynamic> element) async {
    if (sessionName == null) {
      return CrmResult(success: false, message: 'غير متصل بالـ CRM');
    }
    try {
      final res = await http.post(
        Uri.parse(_endpoint),
        body: {
          'operation': 'create',
          'sessionName': sessionName!,
          'elementType': elementType,
          'element': jsonEncode(element),
        },
      ).timeout(const Duration(seconds: 20));
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (body['success'] == true && body['result'] is Map) {
        return CrmResult(success: true, data: Map<String, dynamic>.from(body['result'] as Map));
      }
      final err = body['error'] is Map ? (body['error']['message']?.toString() ?? 'فشل الإنشاء') : 'فشل الإنشاء';
      return CrmResult(success: false, message: err);
    } catch (_) {
      return CrmResult(success: false, message: 'خطأ في إرسال البيانات إلى الـ CRM');
    }
  }

  Future<CrmResult<Map<String, dynamic>>> updateRecord(Map<String, dynamic> element) async {
    if (sessionName == null) {
      return CrmResult(success: false, message: 'غير متصل بالـ CRM');
    }
    try {
      final res = await http.post(
        Uri.parse(_endpoint),
        body: {
          'operation': 'update',
          'sessionName': sessionName!,
          'element': jsonEncode(element),
        },
      ).timeout(const Duration(seconds: 20));
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (body['success'] == true && body['result'] is Map) {
        return CrmResult(success: true, data: Map<String, dynamic>.from(body['result'] as Map));
      }
      final err = body['error'] is Map ? (body['error']['message']?.toString() ?? 'فشل التحديث') : 'فشل التحديث';
      return CrmResult(success: false, message: err);
    } catch (_) {
      return CrmResult(success: false, message: 'خطأ في تحديث البيانات في الـ CRM');
    }
  }

  Future<CrmResult<List<Customer>>> fetchCustomers({int limit = 50}) async {
    final res = await query('SELECT * FROM Contacts LIMIT $limit;');
    if (!res.success || res.data == null) {
      return CrmResult(success: false, message: res.message);
    }
    final items = res.data!.map((row) {
      final first = (row['firstname'] ?? '').toString().trim();
      final last = (row['lastname'] ?? '').toString().trim();
      final fullName = '$first $last'.trim();
      return Customer(
        id: 'crm_${row['id']}',
        crmId: row['id']?.toString(),
        name: fullName.isEmpty ? 'عميل بدون اسم' : fullName,
        phone: (row['mobile'] ?? row['phone'] ?? '').toString(),
        secondaryPhone: (row['homephone'] ?? row['otherphone'] ?? '').toString(),
        address: (row['mailingstreet'] ?? '').toString(),
        area: (row['mailingcity'] ?? '').toString(),
        notes: (row['description'] ?? '').toString(),
        syncStatus: SyncStatus.synced,
        createdAt: DateTime.tryParse((row['createdtime'] ?? '').toString()) ?? DateTime.now(),
        updatedAt: DateTime.tryParse((row['modifiedtime'] ?? '').toString()) ?? DateTime.now(),
      );
    }).toList();
    return CrmResult(success: true, data: items);
  }

  Future<CrmResult<String>> pushCustomer(Customer c) async {
    final parts = c.name.trim().split(RegExp(r'\s+'));
    final first = parts.length > 1 ? parts.sublist(0, parts.length - 1).join(' ') : '';
    final last = parts.isNotEmpty ? parts.last : c.name;
    final payload = <String, dynamic>{
      'firstname': first,
      'lastname': last,
      'mobile': c.phone,
      'phone': c.secondaryPhone,
      'mailingstreet': c.address,
      'mailingcity': c.area,
      'description': c.notes,
      if (userId != null) 'assigned_user_id': userId,
    };
    if (c.crmId != null && c.crmId!.isNotEmpty) {
      payload['id'] = c.crmId;
      final r = await updateRecord(payload);
      return CrmResult(success: r.success, data: c.crmId, message: r.message);
    } else {
      final r = await createRecord('Contacts', payload);
      return CrmResult(
        success: r.success,
        data: r.data?['id']?.toString(),
        message: r.message,
      );
    }
  }

  Future<CrmResult<List<MaintenanceTicket>>> fetchTickets({int limit = 50}) async {
    final res = await query('SELECT * FROM HelpDesk LIMIT $limit;');
    if (!res.success || res.data == null) {
      return CrmResult(success: false, message: res.message);
    }
    final items = res.data!.map((row) {
      return MaintenanceTicket(
        id: 'crm_${row['id']}',
        crmId: row['id']?.toString(),
        title: (row['ticket_title'] ?? 'طلب صيانة').toString(),
        issueDescription: (row['description'] ?? '').toString(),
        status: TicketStatus.fromVtiger(row['ticketstatus']?.toString()),
        priority: TicketPriority.fromVtiger(row['ticketpriorities']?.toString()),
        technicianNotes: (row['solution'] ?? '').toString(),
        syncStatus: SyncStatus.synced,
        createdAt: DateTime.tryParse((row['createdtime'] ?? '').toString()) ?? DateTime.now(),
        updatedAt: DateTime.tryParse((row['modifiedtime'] ?? '').toString()) ?? DateTime.now(),
      );
    }).toList();
    return CrmResult(success: true, data: items);
  }

  Future<CrmResult<String>> pushTicket(MaintenanceTicket t, {String? contactCrmId}) async {
    final payload = <String, dynamic>{
      'ticket_title': t.title,
      'ticketstatus': TicketStatus.toVtiger(t.status),
      'ticketpriorities': TicketPriority.toVtiger(t.priority),
      'description': [
        if (t.customerName.isNotEmpty) 'العميل: ${t.customerName}',
        if (t.invoiceNumber.isNotEmpty) 'رقم الفاتورة: ${t.invoiceNumber}',
        if (t.productName.isNotEmpty) 'المنتج: ${t.productName}',
        t.issueDescription,
      ].where((s) => s.trim().isNotEmpty).join('\n'),
      if (t.technicianNotes.isNotEmpty) 'solution': t.technicianNotes,
      if (contactCrmId != null && contactCrmId.isNotEmpty) 'contact_id': contactCrmId,
      if (userId != null) 'assigned_user_id': userId,
    };
    if (t.crmId != null && t.crmId!.isNotEmpty) {
      payload['id'] = t.crmId;
      final r = await updateRecord(payload);
      return CrmResult(success: r.success, data: t.crmId, message: r.message);
    } else {
      final r = await createRecord('HelpDesk', payload);
      return CrmResult(
        success: r.success,
        data: r.data?['id']?.toString(),
        message: r.message,
      );
    }
  }
}
