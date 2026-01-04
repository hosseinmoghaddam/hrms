import 'dart:convert';
import 'dart:io';

class AuthResult {
  final bool success;
  final String message;
  final String? cookie; // session cookie if available

  AuthResult({required this.success, required this.message, this.cookie});
}

class ErpNextApi {
  // Attempts to login to ERPNext using session-based auth.
  // site should include scheme, e.g. https://erp.example.com
  static Future<AuthResult> login(String site, String username, String password,
      {Duration timeout = const Duration(seconds: 10)}) async {
    final parsed = Uri.parse(site);
    final uri = parsed.replace(path: '/api/method/login');

    final client = HttpClient();
    client.idleTimeout = timeout;
    try {
      final req = await client.openUrl('POST', uri);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/x-www-form-urlencoded');
      final body = 'usr=${Uri.encodeQueryComponent(username)}&pwd=${Uri.encodeQueryComponent(password)}';
      req.add(utf8.encode(body));
      final resp = await req.close().timeout(timeout);

      await utf8.decoder.bind(resp).join();

      if (resp.statusCode == 200) {
        // Servers may send multiple Set-Cookie headers. `headers.value(...)`
        // throws if there's more than one value. Collect all Set-Cookie
        // values, parse them into Cookie objects and build a single
        // "Cookie" header (name=value; name2=value2) to use in subsequent
        // requests.
        final setCookieValues = resp.headers[HttpHeaders.setCookieHeader];
        String? cookieHeader;
        if (setCookieValues != null && setCookieValues.isNotEmpty) {
          final parsedCookies = <Cookie>[];
          for (var sc in setCookieValues) {
            try {
              parsedCookies.add(Cookie.fromSetCookieValue(sc));
            } catch (_) {
              // Ignore parse errors for individual cookies
            }
          }
          if (parsedCookies.isNotEmpty) {
            cookieHeader = parsedCookies.map((c) => '${c.name}=${c.value}').join('; ');
          } else {
            // Fallback: join raw header values
            cookieHeader = setCookieValues.join('; ');
          }
        }

        return AuthResult(success: true, message: 'Login successful', cookie: cookieHeader);
      } else if (resp.statusCode == 401 || resp.statusCode == 403) {
        return AuthResult(success: false, message: 'Incorrect username or password');
      } else {
        return AuthResult(success: false, message: 'Server error: ${resp.statusCode}');
      }
    } on FormatException catch (e) {
      return AuthResult(success: false, message: 'Invalid URL: ${e.message}');
    } on SocketException catch (e) {
      return AuthResult(success: false, message: 'Network error: ${e.message}');
    } on HandshakeException catch (e) {
      return AuthResult(success: false, message: 'TLS/SSL error: ${e.message}');
    } on Exception catch (e) {
      return AuthResult(success: false, message: 'Error: ${e.toString()}');
    } finally {
      client.close(force: true);
    }
  }

  // Optional helper to get logged user using session cookie
  static Future<String?> getLoggedUser(String site, String cookie,
      {Duration timeout = const Duration(seconds: 10)}) async {
    final parsed = Uri.parse(site);
    final uri = parsed.replace(path: '/api/method/frappe.auth.get_logged_user');
    final client = HttpClient();
    client.idleTimeout = timeout;
    try {
      final req = await client.openUrl('GET', uri);
      if (cookie.isNotEmpty) req.headers.set('cookie', cookie);
      final resp = await req.close().timeout(timeout);
      if (resp.statusCode == 200) {
        final body = await utf8.decoder.bind(resp).join();
        final data = json.decode(body);
        if (data is Map && data['message'] != null) {
          return data['message'] as String;
        }
      }
    } catch (_) {}
    finally {
      client.close(force: true);
    }
    return null;
  }

  /// Logout from ERPNext server
  static Future<bool> logout(String site, String cookie,
      {Duration timeout = const Duration(seconds: 10)}) async {
    final parsed = Uri.parse(site);
    final uri = parsed.replace(path: '/api/method/logout');

    final client = HttpClient();
    client.idleTimeout = timeout;
    try {
      final req = await client.openUrl('POST', uri);
      if (cookie.isNotEmpty) req.headers.set('cookie', cookie);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      final resp = await req.close().timeout(timeout);
      await utf8.decoder.bind(resp).join();
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  /// نمونه ساده برای گرفتن پروژه‌ها از DocType استاندارد Project.
  /// در صورت نیاز می‌توانید فیلتر کاربر را در سرور پیاده کنید
  /// یا در اینجا از پارامترهای کوئری استفاده کنید.
  static Future<List<Map<String, dynamic>>> getUserProjects(
    String site,
    String cookie, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    return getProjects(site, cookie, timeout: timeout);
  }

  /// Fetch all projects from ERPNext
  static Future<List<Map<String, dynamic>>> getProjects(
    String site,
    String cookie, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final parsed = Uri.parse(site);
    // فیلدها را بر اساس ساختار DocType خود تنظیم کنید
    final uri = parsed.replace(
      path: '/api/resource/Project',
      queryParameters: <String, String>{
        'fields': jsonEncode(['name', 'project_name', 'status']),
        'limit_page_length': '100',
      },
    );

    final client = HttpClient();
    client.idleTimeout = timeout;

    try {
      final req = await client.openUrl('GET', uri);
      if (cookie.isNotEmpty) {
        req.headers.set('cookie', cookie);
      }

      final resp = await req.close().timeout(timeout);
      if (resp.statusCode != 200) {
        throw HttpException('Server error: ${resp.statusCode}');
      }

      final body = await utf8.decoder.bind(resp).join();
      final data = json.decode(body);

      if (data is Map && data['data'] is List) {
        final list = data['data'] as List;
        return list
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList();
      }

      return <Map<String, dynamic>>[];
    } on Exception {
      rethrow;
    } finally {
      client.close(force: true);
    }
  }

  /// Fetch tasks from ERPNext (DocType Task). Optional status filter.
  static Future<List<Map<String, dynamic>>> getTasks(
    String site,
    String cookie, {
    String? status,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final parsed = Uri.parse(site);

    // Build query parameters - request allowed fields only
    final query = <String, String>{
      'limit_page_length': '100',
      // Note: assigned_to is a table field and not permitted in list query
      'fields': '["name","subject","status","project","priority","exp_start_date","exp_end_date","expected_time","progress"]',
    };

    // Use simple filter format: filters=[["status","=","Open"]]
    if (status != null && status.isNotEmpty && status != 'All') {
      query['filters'] = '[["status","=","$status"]]';
    }

    final uri = parsed.replace(path: '/api/resource/Task', queryParameters: query);

    final client = HttpClient();
    client.idleTimeout = timeout;

    try {
      final req = await client.openUrl('GET', uri);
      if (cookie.isNotEmpty) req.headers.set('cookie', cookie);
      // Add Accept header for JSON
      req.headers.set('Accept', 'application/json');

      final resp = await req.close().timeout(timeout);

      if (resp.statusCode != 200) {
        final errorBody = await utf8.decoder.bind(resp).join();
        throw HttpException('Server error ${resp.statusCode}: $errorBody');
      }

      final body = await utf8.decoder.bind(resp).join();
      final data = json.decode(body);

      if (data is Map && data['data'] is List) {
        final list = data['data'] as List;
        return list
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList();
      }
      return <Map<String, dynamic>>[];
    } finally {
      client.close(force: true);
    }
  }

  /// Fetch a single task detail by name (docname)
  static Future<Map<String, dynamic>?> getTaskDetail(
    String site,
    String cookie,
    String name, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final parsed = Uri.parse(site);
    final encoded = Uri.encodeComponent(name);
    final uri = parsed.replace(path: '/api/resource/Task/$encoded');

    final client = HttpClient();
    client.idleTimeout = timeout;
    try {
      final req = await client.openUrl('GET', uri);
      if (cookie.isNotEmpty) req.headers.set('cookie', cookie);
      final resp = await req.close().timeout(timeout);
      if (resp.statusCode != 200) throw HttpException('Server error: ${resp.statusCode}');
      final body = await utf8.decoder.bind(resp).join();
      final data = json.decode(body);
      if (data is Map && data['data'] is Map) {
        return (data['data'] as Map).cast<String, dynamic>();
      }
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Create a new Task
  static Future<Map<String, dynamic>> createTask(
    String site,
    String cookie, {
    required String subject,
    String? project,
    String? status,
    String? priority,
    String? description,
    String? expectedStartDate,
    String? expectedEndDate,
    double? expectedTime,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final parsed = Uri.parse(site);
    final uri = parsed.replace(path: '/api/resource/Task');

    final client = HttpClient();
    client.idleTimeout = timeout;

    try {
      final req = await client.openUrl('POST', uri);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      if (cookie.isNotEmpty) req.headers.set('cookie', cookie);

      final taskData = <String, dynamic>{
        'subject': subject,
      };

      if (project != null && project.isNotEmpty) {
        taskData['project'] = project;
      }
      if (status != null && status.isNotEmpty) {
        taskData['status'] = status;
      }
      if (priority != null && priority.isNotEmpty) {
        taskData['priority'] = priority;
      }
      if (description != null && description.isNotEmpty) {
        taskData['description'] = description;
      }
      if (expectedStartDate != null && expectedStartDate.isNotEmpty) {
        taskData['exp_start_date'] = expectedStartDate;
      }
      if (expectedEndDate != null && expectedEndDate.isNotEmpty) {
        taskData['exp_end_date'] = expectedEndDate;
      }
      if (expectedTime != null) {
        taskData['expected_time'] = expectedTime;
      }

      req.add(utf8.encode(json.encode(taskData)));
      final resp = await req.close().timeout(timeout);

      final body = await utf8.decoder.bind(resp).join();

      if (resp.statusCode != 200) {
        throw HttpException('Server error ${resp.statusCode}: $body');
      }

      final data = json.decode(body);
      if (data is Map && data['data'] is Map) {
        return (data['data'] as Map).cast<String, dynamic>();
      }
      return <String, dynamic>{};
    } finally {
      client.close(force: true);
    }
  }

  /// Fetch today's timesheets for the current user
  static Future<List<Map<String, dynamic>>> getTodayTimesheets(
    String site,
    String cookie,
    String employee, {
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final parsed = Uri.parse(site);
    final today = DateTime.now();
    final todayStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    final query = <String, String>{
      'fields': '["name","employee","start_date","end_date","total_hours","status","docstatus"]',
      'filters': '[["employee","=","$employee"],["start_date","<=","$todayStr"],["end_date",">=","$todayStr"]]',
      'limit_page_length': '50',
    };

    final uri = parsed.replace(path: '/api/resource/Timesheet', queryParameters: query);

    final client = HttpClient();
    client.idleTimeout = timeout;

    try {
      final req = await client.openUrl('GET', uri);
      if (cookie.isNotEmpty) req.headers.set('cookie', cookie);
      req.headers.set('Accept', 'application/json');

      final resp = await req.close().timeout(timeout);

      if (resp.statusCode != 200) {
        final errorBody = await utf8.decoder.bind(resp).join();
        throw HttpException('Server error ${resp.statusCode}: $errorBody');
      }

      final body = await utf8.decoder.bind(resp).join();
      final data = json.decode(body);

      if (data is Map && data['data'] is List) {
        final list = data['data'] as List;
        return list.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList();
      }
      return <Map<String, dynamic>>[];
    } finally {
      client.close(force: true);
    }
  }

  /// Get timesheet detail with time_logs
  static Future<Map<String, dynamic>?> getTimesheetDetail(
    String site,
    String cookie,
    String name, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final parsed = Uri.parse(site);
    final encoded = Uri.encodeComponent(name);
    final uri = parsed.replace(path: '/api/resource/Timesheet/$encoded');

    final client = HttpClient();
    client.idleTimeout = timeout;
    try {
      final req = await client.openUrl('GET', uri);
      if (cookie.isNotEmpty) req.headers.set('cookie', cookie);
      final resp = await req.close().timeout(timeout);
      if (resp.statusCode != 200) throw HttpException('Server error: ${resp.statusCode}');
      final body = await utf8.decoder.bind(resp).join();
      final data = json.decode(body);
      if (data is Map && data['data'] is Map) {
        return (data['data'] as Map).cast<String, dynamic>();
      }
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Create a new timesheet
  static Future<Map<String, dynamic>?> createTimesheet(
    String site,
    String cookie, {
    required String employee,
    String? project,
    String? task,
    String? activityType,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final parsed = Uri.parse(site);
    final uri = parsed.replace(path: '/api/resource/Timesheet');

    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final fromTime = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';

    final docData = <String, dynamic>{
      'employee': employee,
      'start_date': todayStr,
      'end_date': todayStr,
      'time_logs': [
        {
          'activity_type': activityType ?? 'Execution',
          'from_time': fromTime,
          'hours': 0.0,
          if (project != null && project.isNotEmpty) 'project': project,
          if (task != null && task.isNotEmpty) 'task': task,
        }
      ],
    };

    final client = HttpClient();
    client.idleTimeout = timeout;

    try {
      final req = await client.openUrl('POST', uri);
      if (cookie.isNotEmpty) req.headers.set('cookie', cookie);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      req.headers.set('Accept', 'application/json');
      req.add(utf8.encode(json.encode(docData)));

      final resp = await req.close().timeout(timeout);

      final body = await utf8.decoder.bind(resp).join();

      if (resp.statusCode != 200) {
        throw HttpException('Server error ${resp.statusCode}: $body');
      }

      final data = json.decode(body);
      if (data is Map && data['data'] is Map) {
        return (data['data'] as Map).cast<String, dynamic>();
      }
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Add a new time log entry to existing timesheet
  static Future<Map<String, dynamic>?> addTimeLog(
    String site,
    String cookie,
    String timesheetName, {
    String? project,
    String? task,
    String? activityType,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    // First get current timesheet
    final current = await getTimesheetDetail(site, cookie, timesheetName, timeout: timeout);
    if (current == null) {
      throw HttpException('Timesheet not found');
    }

    final now = DateTime.now();
    final fromTime = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';

    // Add new time_log
    final existingLogs = (current['time_logs'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    existingLogs.add({
      'activity_type': activityType ?? 'Execution',
      'from_time': fromTime,
      'hours': 0.0,
      if (project != null && project.isNotEmpty) 'project': project,
      if (task != null && task.isNotEmpty) 'task': task,
    });

    final parsed = Uri.parse(site);
    final encoded = Uri.encodeComponent(timesheetName);
    final uri = parsed.replace(path: '/api/resource/Timesheet/$encoded');

    final client = HttpClient();
    client.idleTimeout = timeout;

    try {
      final req = await client.openUrl('PUT', uri);
      if (cookie.isNotEmpty) req.headers.set('cookie', cookie);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      req.headers.set('Accept', 'application/json');
      req.add(utf8.encode(json.encode({'time_logs': existingLogs})));

      final resp = await req.close().timeout(timeout);
      final body = await utf8.decoder.bind(resp).join();

      if (resp.statusCode != 200) {
        throw HttpException('Server error ${resp.statusCode}: $body');
      }

      final data = json.decode(body);
      if (data is Map && data['data'] is Map) {
        return (data['data'] as Map).cast<String, dynamic>();
      }
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Update time log end time (complete timer)
  static Future<Map<String, dynamic>?> completeTimeLog(
    String site,
    String cookie,
    String timesheetName,
    int timeLogIndex,
    double hours, {
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final current = await getTimesheetDetail(site, cookie, timesheetName, timeout: timeout);
    if (current == null) {
      throw HttpException('Timesheet not found');
    }

    final existingLogs = (current['time_logs'] as List?)?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ?? [];

    if (timeLogIndex >= existingLogs.length) {
      throw HttpException('Time log index out of range');
    }

    // Update the hours for the specific time log
    existingLogs[timeLogIndex]['hours'] = hours;

    // Calculate to_time
    final fromTimeStr = existingLogs[timeLogIndex]['from_time'] as String;
    final fromTime = DateTime.parse(fromTimeStr);
    final toTime = fromTime.add(Duration(seconds: (hours * 3600).round()));
    existingLogs[timeLogIndex]['to_time'] = '${toTime.year}-${toTime.month.toString().padLeft(2, '0')}-${toTime.day.toString().padLeft(2, '0')} ${toTime.hour.toString().padLeft(2, '0')}:${toTime.minute.toString().padLeft(2, '0')}:${toTime.second.toString().padLeft(2, '0')}';

    // Mark as completed
    existingLogs[timeLogIndex]['completed'] = 1;

    // Build the complete doc object for savedocs
    final docToSave = Map<String, dynamic>.from(current);
    docToSave['time_logs'] = existingLogs;
    docToSave['doctype'] = 'Timesheet';

    // Add unsaved flag like the web client does
    docToSave['__unsaved'] = 1;

    final parsed = Uri.parse(site);
    final uri = parsed.replace(path: '/api/method/frappe.desk.form.save.savedocs');

    final client = HttpClient();
    client.idleTimeout = timeout;

    try {
      final req = await client.openUrl('POST', uri);
      if (cookie.isNotEmpty) req.headers.set('cookie', cookie);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/x-www-form-urlencoded; charset=UTF-8');
      req.headers.set('Accept', 'application/json');
      req.headers.set('X-Requested-With', 'XMLHttpRequest');

      final formData = 'doc=${Uri.encodeComponent(json.encode(docToSave))}&action=Save';
      req.add(utf8.encode(formData));

      final resp = await req.close().timeout(timeout);
      final body = await utf8.decoder.bind(resp).join();

      if (resp.statusCode != 200) {
        throw HttpException('Server error ${resp.statusCode}: $body');
      }

      final data = json.decode(body);
      if (data is Map && data['docs'] is List && (data['docs'] as List).isNotEmpty) {
        return ((data['docs'] as List).first as Map).cast<String, dynamic>();
      }
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Submit timesheet (change docstatus to 1)
  static Future<bool> submitTimesheet(
    String site,
    String cookie,
    String timesheetName, {
    Duration timeout = const Duration(seconds: 15),
  }) async {
    // First get the full timesheet document
    final current = await getTimesheetDetail(site, cookie, timesheetName, timeout: timeout);
    if (current == null) {
      throw HttpException('Timesheet not found');
    }

    // Build the complete doc object for savedocs
    final docToSave = Map<String, dynamic>.from(current);
    docToSave['doctype'] = 'Timesheet';

    // Ensure time_logs have proper doctype
    final existingLogs = (current['time_logs'] as List?)?.map((e) {
      final log = Map<String, dynamic>.from(e as Map);
      log['doctype'] = 'Timesheet Detail';
      log['parenttype'] = 'Timesheet';
      log['parentfield'] = 'time_logs';
      log['parent'] = timesheetName;
      return log;
    }).toList() ?? [];
    docToSave['time_logs'] = existingLogs;

    final parsed = Uri.parse(site);
    final uri = parsed.replace(path: '/api/method/frappe.desk.form.save.savedocs');

    final client = HttpClient();
    client.idleTimeout = timeout;

    try {
      final req = await client.openUrl('POST', uri);
      if (cookie.isNotEmpty) req.headers.set('cookie', cookie);
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/x-www-form-urlencoded; charset=UTF-8');
      req.headers.set('Accept', 'application/json');
      req.headers.set('X-Requested-With', 'XMLHttpRequest');

      final formData = 'doc=${Uri.encodeComponent(json.encode(docToSave))}&action=Submit';
      req.add(utf8.encode(formData));

      final resp = await req.close().timeout(timeout);
      final body = await utf8.decoder.bind(resp).join();

      if (resp.statusCode != 200) {
        throw HttpException('Server error ${resp.statusCode}: $body');
      }

      return true;
    } finally {
      client.close(force: true);
    }
  }

  /// Get employee ID for logged user
  static Future<String?> getEmployeeId(
    String site,
    String cookie,
    String userId, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final parsed = Uri.parse(site);
    final query = <String, String>{
      'fields': '["name"]',
      'filters': '[["user_id","=","$userId"]]',
      'limit_page_length': '1',
    };

    final uri = parsed.replace(path: '/api/resource/Employee', queryParameters: query);

    final client = HttpClient();
    client.idleTimeout = timeout;

    try {
      final req = await client.openUrl('GET', uri);
      if (cookie.isNotEmpty) req.headers.set('cookie', cookie);
      req.headers.set('Accept', 'application/json');

      final resp = await req.close().timeout(timeout);

      if (resp.statusCode != 200) {
        return null;
      }

      final body = await utf8.decoder.bind(resp).join();
      final data = json.decode(body);

      if (data is Map && data['data'] is List) {
        final list = data['data'] as List;
        if (list.isNotEmpty && list[0] is Map) {
          return (list[0] as Map)['name']?.toString();
        }
      }
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// Get activity types
  static Future<List<String>> getActivityTypes(
    String site,
    String cookie, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final parsed = Uri.parse(site);
    final query = <String, String>{
      'fields': '["name"]',
      'limit_page_length': '100',
    };

    final uri = parsed.replace(path: '/api/resource/Activity Type', queryParameters: query);

    final client = HttpClient();
    client.idleTimeout = timeout;

    try {
      final req = await client.openUrl('GET', uri);
      if (cookie.isNotEmpty) req.headers.set('cookie', cookie);
      req.headers.set('Accept', 'application/json');

      final resp = await req.close().timeout(timeout);

      if (resp.statusCode != 200) {
        return ['Execution'];
      }

      final body = await utf8.decoder.bind(resp).join();
      final data = json.decode(body);

      if (data is Map && data['data'] is List) {
        final list = data['data'] as List;
        return list
            .whereType<Map>()
            .map((e) => e['name']?.toString() ?? '')
            .where((s) => s.isNotEmpty)
            .toList();
      }
      return ['Execution'];
    } finally {
      client.close(force: true);
    }
  }
}
