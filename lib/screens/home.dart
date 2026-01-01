import 'package:flutter/material.dart';

class HomeScreen extends StatefulWidget {
  final String? user;
  const HomeScreen({super.key, this.user});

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
    // Pages for each tab. The first item in the list corresponds to the
    // "کاربر" tab. We wrap the scaffold with Directionality.rtl so the
    // first item is shown on the right as requested.
    final pages = <Widget>[
      _UserPage(user: widget.user),
      const _ProjectsPage(),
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
                  Text('نام کاربر: ${user ?? 'نامشخص'}', textAlign: TextAlign.right),
                  const SizedBox(height: 8),
                  Text('ایمیل: -', textAlign: TextAlign.right),
                  const SizedBox(height: 8),
                  Text('نقش: -', textAlign: TextAlign.right),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              // Placeholder logout action: navigate back to login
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

class _ProjectsPage extends StatelessWidget {
  const _ProjectsPage();
  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('پروژه ها'));
  }
}

class _TimePage extends StatelessWidget {
  const _TimePage();
  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('تایم'));
  }
}

class _TasksPage extends StatelessWidget {
  const _TasksPage();
  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('تسک ها'));
  }
}

class _ReportsPage extends StatelessWidget {
  const _ReportsPage();
  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('گزارش'));
  }
}
