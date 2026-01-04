import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import '../services/erpnext_api.dart';
import '../services/date_settings.dart';

class TaskDetailScreen extends StatefulWidget {
  final String site;
  final String cookie;
  final String name;

  const TaskDetailScreen({
    super.key,
    required this.site,
    required this.cookie,
    required this.name,
  });

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  late Future<Map<String, dynamic>?> _future;

  @override
  void initState() {
    super.initState();
    _future = ErpNextApi.getTaskDetail(widget.site, widget.cookie, widget.name);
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

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'urgent':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.yellow.shade700;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Widget _buildInfoCard(String title, IconData icon, List<Widget> children) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildFieldRow(String label, String? value, {Color? valueColor}) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('جزئیات تسک'),
          centerTitle: true,
          elevation: 0,
        ),
        body: FutureBuilder<Map<String, dynamic>?>(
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
                    Text('خطا در دریافت جزئیات:\n${snapshot.error}',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _future = ErpNextApi.getTaskDetail(
                              widget.site, widget.cookie, widget.name);
                        });
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('تلاش مجدد'),
                    ),
                  ],
                ),
              );
            }

            final data = snapshot.data;
            if (data == null || data.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.inbox, size: 64, color: Colors.grey),
                    SizedBox(height: 12),
                    Text('جزئیاتی پیدا نشد.', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              );
            }

            final subject = data['subject']?.toString() ?? '';
            final status = data['status']?.toString() ?? '';
            final priority = data['priority']?.toString() ?? '';
            final project = data['project']?.toString() ?? '';
            final description = data['description']?.toString() ?? '';
            final expStartDate = data['exp_start_date']?.toString() ?? '';
            final expEndDate = data['exp_end_date']?.toString() ?? '';
            final expectedTime = data['expected_time']?.toString() ?? '';
            final progress = data['progress']?.toString() ?? '';

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header with subject
                  Card(
                    elevation: 3,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            subject.isNotEmpty ? subject : widget.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Status and Priority badges
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (status.isNotEmpty)
                                _buildBadge(status, _getStatusColor(status)),
                              if (priority.isNotEmpty)
                                _buildBadge(priority, _getPriorityColor(priority)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          // Task ID
                          Row(
                            children: [
                              Icon(Icons.tag, size: 14, color: Colors.grey.shade500),
                              const SizedBox(width: 4),
                              Text(
                                widget.name,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Project & Details
                  _buildInfoCard('اطلاعات پروژه', Icons.folder_outlined, [
                    _buildFieldRow('پروژه', project),
                    _buildFieldRow('تاریخ شروع', DateSettings.formatDateString(expStartDate)),
                    _buildFieldRow('تاریخ پایان', DateSettings.formatDateString(expEndDate)),
                    _buildFieldRow('زمان تخمینی', expectedTime),
                    if (progress.isNotEmpty && progress != '0')
                      _buildFieldRow('پیشرفت', '$progress%'),
                  ]),

                  // Description with HTML rendering
                  if (description.isNotEmpty)
                    Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: const [
                                Icon(Icons.description, size: 20, color: Colors.blue),
                                SizedBox(width: 8),
                                Text(
                                  'توضیحات',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 20),
                            // Render HTML content
                            Html(
                              data: description,
                              style: {
                                "body": Style(
                                  margin: Margins.zero,
                                  padding: HtmlPaddings.zero,
                                  fontSize: FontSize(14),
                                  direction: TextDirection.rtl,
                                ),
                                "p": Style(
                                  margin: Margins.only(bottom: 8),
                                ),
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

