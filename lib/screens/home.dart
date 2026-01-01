import 'package:flutter/material.dart';
import '../services/erpnext_api.dart';
import '../services/auth_storage.dart';
import 'task_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final String? user;
  final String? site;
  final String? cookie;

  const HomeScreen({
    super.key,
    this.user,
    this.site,
    this.cookie,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // صفحات مربوط به هر تب (به ترتیب از راست به چپ)
    final pages = <Widget>[
      _UserPage(user: widget.user, site: widget.site, cookie: widget.cookie),
      _ProjectsPage(
        site: widget.site,
        cookie: widget.cookie,
      ),
      const _TimePage(),
      _TasksPage(site: widget.site, cookie: widget.cookie),
      const _ReportsPage(),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('HRMS'),
          centerTitle: true,
        ),
        body: pages[_selectedIndex],
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.person),
              label: 'کاربر',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.business_center),
              label: 'پروژه ها',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.access_time),
              label: 'تایم',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.list_alt),
              label: 'تسک ها',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart),
              label: 'گزارش',
            ),
          ],
        ),
      ),
    );
  }
}

// تب «کاربر» – نمایش اطلاعات کاربر
class _UserPage extends StatefulWidget {
  final String? user;
  final String? site;
  final String? cookie;

  const _UserPage({this.user, this.site, this.cookie});

  @override
  State<_UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<_UserPage> {
  bool _isLoggingOut = false;

  Future<void> _handleLogout() async {
    setState(() {
      _isLoggingOut = true;
    });

    try {
      // Call API logout
      if (widget.site != null && widget.cookie != null) {
        await ErpNextApi.logout(widget.site!, widget.cookie!);
      }

      // Clear stored session/token
      await AuthStorage.clearActiveSession();

      if (!mounted) return;

      // Navigate to login screen
      Navigator.of(context).pushReplacementNamed('/');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا در خروج: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'اطلاعات کاربر',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            textAlign: TextAlign.right,
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('نام کاربر: ${widget.user ?? 'نامشخص'}',
                      textAlign: TextAlign.right),
                  const SizedBox(height: 8),
                  const Text('ایمیل: -', textAlign: TextAlign.right),
                  const SizedBox(height: 8),
                  const Text('نقش: -', textAlign: TextAlign.right),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _isLoggingOut ? null : _handleLogout,
            icon: _isLoggingOut
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout),
            label: Text(_isLoggingOut ? 'در حال خروج...' : 'خروج'),
          ),
        ],
      ),
    );
  }
}

// تب «پروژه ها» – گرفتن پروژه‌ها از ERPNext
class _ProjectsPage extends StatefulWidget {
  final String? site;
  final String? cookie;

  const _ProjectsPage({
    this.site,
    this.cookie,
  });

  @override
  State<_ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<_ProjectsPage> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadProjects();
  }

  Future<List<Map<String, dynamic>>> _loadProjects() async {
    if (widget.site == null ||
        widget.site!.isEmpty ||
        widget.cookie == null ||
        widget.cookie!.isEmpty) {
      throw Exception('اطلاعات سشن (site/cookie) در دسترس نیست.');
    }

    return ErpNextApi.getUserProjects(widget.site!, widget.cookie!);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'خطا در دریافت پروژه‌ها:\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }
          final projects = snapshot.data ?? <Map<String, dynamic>>[];
          if (projects.isEmpty) {
            return const Center(
              child: Text('هیچ پروژه‌ای یافت نشد.'),
            );
          }

          return ListView.separated(
            itemCount: projects.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final p = projects[index];
              final name = p['name']?.toString() ?? '';
              final projectName = p['project_name']?.toString() ?? name;
              final status = p['status']?.toString() ?? '';

              return Card(
                child: ListTile(
                  title: Text(
                    projectName,
                    textAlign: TextAlign.right,
                  ),
                  subtitle: Text(
                    'کد: $name${status.isNotEmpty ? ' | وضعیت: $status' : ''}',
                    textAlign: TextAlign.right,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// تب «تایم»
class _TimePage extends StatelessWidget {
  const _TimePage();
  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('تایم'));
  }
}

// تب «تسک ها»
class _TasksPage extends StatefulWidget {
  final String? site;
  final String? cookie;

  const _TasksPage({this.site, this.cookie});

  @override
  State<_TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<_TasksPage> {
  // Status options with Persian labels
  final List<Map<String, String>> _statusOptions = [
    {'value': 'All', 'label': 'همه'},
    {'value': 'Open', 'label': 'باز'},
    {'value': 'Working', 'label': 'در حال انجام'},
    {'value': 'Pending Review', 'label': 'در انتظار بررسی'},
    {'value': 'Completed', 'label': 'تکمیل شده'},
    {'value': 'Cancelled', 'label': 'لغو شده'},
  ];

  String _selectedStatus = 'All';
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadTasks();
  }

  Future<List<Map<String, dynamic>>> _loadTasks() async {
    if (widget.site == null || widget.site!.isEmpty || widget.cookie == null || widget.cookie!.isEmpty) {
      throw Exception('اطلاعات سشن (site/cookie) در دسترس نیست.');
    }
    return ErpNextApi.getTasks(widget.site!, widget.cookie!, status: _selectedStatus == 'All' ? null : _selectedStatus);
  }

  void _onStatusChanged(String newStatus) {
    setState(() {
      _selectedStatus = newStatus;
      _future = _loadTasks();
    });
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'open':
        return Colors.blue;
      case 'working':
        return Colors.orange;
      case 'pending review':
        return Colors.purple;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Filter section with nice styling
        Container(
          padding: const EdgeInsets.all(12.0),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.filter_list, size: 20),
                  const SizedBox(width: 8),
                  const Text(
                    'فیلتر وضعیت',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const Spacer(),
                  // Refresh button
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        setState(() {
                          _future = _loadTasks();
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.refresh, size: 16),
                            SizedBox(width: 4),
                            Text('بروزرسانی', style: TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _statusOptions.map((option) {
                    final isSelected = _selectedStatus == option['value'];
                    return Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: FilterChip(
                        selected: isSelected,
                        label: Text(
                          option['label']!,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.black87,
                            fontSize: 13,
                          ),
                        ),
                        selectedColor: Colors.blue,
                        backgroundColor: Colors.white,
                        checkmarkColor: Colors.white,
                        elevation: isSelected ? 2 : 0,
                        pressElevation: 2,
                        onSelected: (_) => _onStatusChanged(option['value']!),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        // Tasks list
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.red),
                        const SizedBox(height: 12),
                        Text(
                          'خطا در دریافت تسک‌ها',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red.shade700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              _future = _loadTasks();
                            });
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  );
                }
                final tasks = snapshot.data ?? <Map<String, dynamic>>[];

                // Log tasks for debugging
                debugPrint('=== Tasks received: ${tasks.length} ===');
                for (var i = 0; i < tasks.length; i++) {
                  debugPrint('Task $i: ${tasks[i]}');
                }
                debugPrint('=== End of tasks ===');

                if (tasks.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.task_alt, size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        const Text('هیچ تسکی یافت نشد.', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: tasks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final t = tasks[index];
                    final name = t['name']?.toString() ?? '';
                    final subject = t['subject']?.toString() ?? '';
                    final status = t['status']?.toString() ?? '';
                    final project = t['project']?.toString() ?? '';

                    // Use subject as title, fallback to name if subject is empty
                    final displayTitle = subject.isNotEmpty ? subject : name;

                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => TaskDetailScreen(
                              site: widget.site!,
                              cookie: widget.cookie!,
                              name: name,
                            ),
                          ));
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      displayTitle,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                      textAlign: TextAlign.right,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  // Only show status badge if status is not empty
                                  if (status.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: _getStatusColor(status).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        status,
                                        style: TextStyle(
                                          color: _getStatusColor(status),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (project.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(Icons.folder_outlined, size: 14, color: Colors.grey.shade600),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        project,
                                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.tag, size: 12, color: Colors.grey.shade400),
                                  const SizedBox(width: 4),
                                  Text(
                                    name,
                                    style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
                                  ),
                                  const Spacer(),
                                  Icon(Icons.arrow_back_ios, size: 14, color: Colors.grey.shade400),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

// تب «گزارش»
class _ReportsPage extends StatelessWidget {
  const _ReportsPage();
  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('گزارش'));
  }
}
