import 'package:flutter/material.dart';
import '../services/erpnext_api.dart';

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
      _UserPage(user: widget.user),
      _ProjectsPage(
        site: widget.site,
        cookie: widget.cookie,
      ),
      const _TimePage(),
      const _TasksPage(),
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
class _UserPage extends StatelessWidget {
  final String? user;
  const _UserPage({this.user});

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
                  Text('نام کاربر: ${user ?? 'نامشخص'}',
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
            onPressed: () {
              // بازگشت به صفحه لاگین
              Navigator.of(context).pushReplacementNamed('/');
            },
            icon: const Icon(Icons.logout),
            label: const Text('خروج'),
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
class _TasksPage extends StatelessWidget {
  const _TasksPage();
  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('تسک ها'));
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
