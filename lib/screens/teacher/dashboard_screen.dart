import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/voice_fab.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // ─── Colors ────────────────────────────────────────────────────────────────
  static const Color bgPrimary = Color(0xFF1A1A2E);
  static const Color bgCard    = Color(0xFF16213E);
  static const Color purple    = Color(0xFF6C63FF);
  static const Color teal      = Color(0xFF00C9A7);
  static const Color coral     = Color(0xFFFF6584);
  static const Color textSub   = Color(0xFFB0B0D0);
  static const Color divider   = Color(0xFF3A3A5C);

  String _teacherName = '';
  bool   _isLoading   = true;
  int    _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadTeacher();
  }

  Future<void> _loadTeacher() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) { setState(() => _isLoading = false); return; }
    final doc = await FirebaseFirestore.instance
        .collection('users').doc(uid).get();
    if (doc.exists) {
      setState(() {
        _teacherName = doc['name']?.toString().split(' ').first ?? 'Teacher';
      });
    }
    setState(() => _isLoading = false);
  }

  // ─── Voice Handler ──────────────────────────────────────────────────────────
  void _handleVoiceCommand(String words) {
    final cmd = words.toLowerCase().trim();
    if (cmd.contains('assignment') || cmd.contains('upload')) {
      Navigator.pushNamed(context, '/teacher-assignment-upload');
    } else if (cmd.contains('feedback')) {
      Navigator.pushNamed(context, '/teacher-feedback');
    } else if (cmd.contains('resource') || cmd.contains('share')) {
      Navigator.pushNamed(context, '/teacher-resources');
    } else if (cmd.contains('logout') || cmd.contains('sign out')) {
      _logout();
    } else {
      _showSnack('Try: "assignment", "feedback", "resources", or "logout"');
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) Navigator.pushReplacementNamed(context, '/login');
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: purple.withOpacity(0.85),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning,';
    if (h < 17) return 'Good afternoon,';
    return 'Good evening,';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgPrimary,
      floatingActionButton: VoiceFAB(onResult: _handleVoiceCommand),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomNav(),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: purple))
            : SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              _buildTopBar(),
              const SizedBox(height: 20),
              _buildStatsRow(),
              const SizedBox(height: 24),
              _buildSectionHeader('Quick Actions'),
              const SizedBox(height: 14),
              _buildQuickActions(),
              const SizedBox(height: 24),
              _buildSectionHeader('Recent Assignments'),
              const SizedBox(height: 14),
              _buildRecentAssignments(),
              const SizedBox(height: 24),
              _buildSectionHeader('Student Progress'),
              const SizedBox(height: 14),
              _buildStudentProgress(),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  '🎤  Say "assignment", "feedback", or "resources"',
                  style: TextStyle(
                      color: purple.withOpacity(0.6), fontSize: 12),
                ),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Top Bar ────────────────────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_greeting(),
              style: const TextStyle(color: textSub, fontSize: 13)),
          const SizedBox(height: 4),
          Row(children: [
            Text(_teacherName.isEmpty ? 'Teacher' : _teacherName,
                style: const TextStyle(color: Colors.white, fontSize: 20,
                    fontWeight: FontWeight.bold)),
            const SizedBox(width: 6),
            const Text('👨‍🏫', style: TextStyle(fontSize: 18)),
          ]),
        ]),
      ),
      // Notification
      Stack(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
              shape: BoxShape.circle, color: bgCard,
              border: Border.all(color: divider)),
          child: const Icon(Icons.notifications_outlined,
              color: textSub, size: 20),
        ),
        Positioned(
          top: 4, right: 4,
          child: Container(
            width: 10, height: 10,
            decoration: BoxDecoration(color: coral, shape: BoxShape.circle,
                border: Border.all(color: bgPrimary, width: 1.5)),
          ),
        ),
      ]),
      const SizedBox(width: 10),
      // Avatar
      GestureDetector(
        onTap: _logout,
        child: Container(
          width: 40, height: 40,
          decoration: const BoxDecoration(
              shape: BoxShape.circle, color: teal),
          child: Center(
            child: Text(
              _teacherName.isNotEmpty ? _teacherName[0].toUpperCase() : 'T',
              style: const TextStyle(color: Colors.white, fontSize: 16,
                  fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    ]);
  }

  // ─── Stats Row ──────────────────────────────────────────────────────────────
  Widget _buildStatsRow() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('assignments')
          .where('teacherUid',
          isEqualTo: FirebaseAuth.instance.currentUser?.uid)
          .snapshots(),
      builder: (ctx, snap) {
        final total     = snap.data?.docs.length ?? 0;
        final overdue   = snap.data?.docs.where((d) {
          final due = (d['dueDate'] as Timestamp?)?.toDate();
          return due != null && due.isBefore(DateTime.now());
        }).length ?? 0;

        final stats = [
          {'label': 'Assignments', 'value': '$total',  'color': purple},
          {'label': 'Overdue',     'value': '$overdue','color': coral},
          {'label': 'Students',    'value': '—',       'color': teal},
        ];

        return Row(
          children: List.generate(stats.length, (i) {
            final s = stats[i];
            return Expanded(
              child: Container(
                margin: EdgeInsets.only(right: i < 2 ? 10 : 0),
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                    color: bgCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: divider)),
                child: Column(children: [
                  Text(s['value'] as String,
                      style: TextStyle(color: s['color'] as Color,
                          fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(s['label'] as String,
                      style: const TextStyle(color: textSub, fontSize: 11)),
                ]),
              ),
            );
          }),
        );
      },
    );
  }

  // ─── Section Header ─────────────────────────────────────────────────────────
  Widget _buildSectionHeader(String title, {VoidCallback? onTap}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(color: Colors.white,
            fontSize: 16, fontWeight: FontWeight.bold)),
        if (onTap != null)
          GestureDetector(onTap: onTap,
              child: const Text('See all',
                  style: TextStyle(color: purple, fontSize: 13))),
      ],
    );
  }

  // ─── Quick Actions ───────────────────────────────────────────────────────────
  Widget _buildQuickActions() {
    final actions = [
      {'label': 'Upload\nAssignment', 'icon': Icons.assignment_outlined,
        'color': purple, 'route': '/teacher-assignment-upload'},
      {'label': 'Give\nFeedback',     'icon': Icons.rate_review_outlined,
        'color': teal,   'route': '/teacher-feedback'},
      {'label': 'Share\nResource',    'icon': Icons.folder_shared_outlined,
        'color': coral,  'route': '/teacher-resources'},
    ];

    return Row(
      children: actions.map((a) {
        final color = a['color'] as Color;
        return Expanded(
          child: GestureDetector(
            onTap: () => Navigator.pushNamed(context, a['route'] as String),
            child: Container(
              margin: EdgeInsets.only(
                  right: actions.indexOf(a) < 2 ? 10 : 0),
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                  color: bgCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: divider)),
              child: Column(children: [
                Container(
                  width: 46, height: 46,
                  decoration: BoxDecoration(
                      color: color.withOpacity(0.13),
                      shape: BoxShape.circle),
                  child: Icon(a['icon'] as IconData, color: color, size: 22),
                ),
                const SizedBox(height: 10),
                Text(a['label'] as String,
                    style: const TextStyle(color: Colors.white, fontSize: 12,
                        fontWeight: FontWeight.w500),
                    textAlign: TextAlign.center),
              ]),
            ),
          ),
        );
      }).toList(),
    );
  }

  // ─── Recent Assignments ──────────────────────────────────────────────────────
  Widget _buildRecentAssignments() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('assignments')
          .where('teacherUid', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .limit(3)
          .snapshots(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: purple));
        }
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: bgCard, borderRadius: BorderRadius.circular(12),
                border: Border.all(color: divider)),
            child: const Center(
              child: Text('No assignments uploaded yet',
                  style: TextStyle(color: textSub)),
            ),
          );
        }
        return Column(
          children: docs.map((d) {
            final data    = d.data() as Map<String, dynamic>;
            final due     = (data['dueDate'] as Timestamp?)?.toDate();
            final subCount= (data['submittedBy'] as List?)?.length ?? 0;
            final isOverdue = due != null && due.isBefore(DateTime.now());
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: bgCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: isOverdue
                          ? coral.withOpacity(0.4) : divider)),
              child: Row(children: [
                Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                      color: purple.withOpacity(0.13),
                      borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.assignment_outlined,
                      color: purple, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(data['title'] ?? '',
                        style: const TextStyle(color: Colors.white,
                            fontSize: 13, fontWeight: FontWeight.w500),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 3),
                    Text(
                      '$subCount submitted  ·  Due: ${due != null ? "${due.day}/${due.month}/${due.year}" : "—"}',
                      style: TextStyle(
                          color: isOverdue ? coral : textSub, fontSize: 11),
                    ),
                  ],
                )),
                IconButton(
                  icon: const Icon(Icons.chevron_right,
                      color: textSub, size: 20),
                  onPressed: () => Navigator.pushNamed(
                      context, '/teacher-feedback',
                      arguments: {'assignmentId': d.id, 'title': data['title']}),
                ),
              ]),
            );
          }).toList(),
        );
      },
    );
  }

  // ─── Student Progress (placeholder) ─────────────────────────────────────────
  Widget _buildStudentProgress() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: bgCard, borderRadius: BorderRadius.circular(14),
          border: Border.all(color: divider)),
      child: Column(children: [
        _progressRow('Ahmed Ali',   0.85, teal),
        const SizedBox(height: 12),
        _progressRow('Sara Khan',   0.62, purple),
        const SizedBox(height: 12),
        _progressRow('Usman Raza',  0.40, coral),
      ]),
    );
  }

  Widget _progressRow(String name, double val, Color color) {
    return Row(children: [
      Container(
        width: 34, height: 34,
        decoration: BoxDecoration(
            color: color.withOpacity(0.15), shape: BoxShape.circle),
        child: Center(
          child: Text(name[0],
              style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: const TextStyle(
              color: Colors.white, fontSize: 12)),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: val,
              backgroundColor: divider,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 5,
            ),
          ),
        ],
      )),
      const SizedBox(width: 10),
      Text('${(val * 100).toInt()}%',
          style: TextStyle(color: color, fontSize: 12,
              fontWeight: FontWeight.w600)),
    ]);
  }

  // ─── Bottom Nav ──────────────────────────────────────────────────────────────
  Widget _buildBottomNav() {
    return BottomAppBar(
      color: bgCard,
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      child: SizedBox(
        height: 62,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _navItem(Icons.dashboard_outlined, 'Dashboard', 0),
            _navItem(Icons.assignment_outlined, 'Assignments', 1),
            const SizedBox(width: 48),
            _navItem(Icons.folder_shared_outlined, 'Resources', 2),
            _navItem(Icons.logout_outlined, 'Logout', 3),
          ],
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() => _currentIndex = index);
        switch (index) {
          case 1: Navigator.pushNamed(context, '/teacher-assignment-upload'); break;
          case 2: Navigator.pushNamed(context, '/teacher-resources'); break;
          case 3: _logout(); break;
        }
      },
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: isSelected ? purple : textSub, size: 22),
        const SizedBox(height: 3),
        Text(label, style: TextStyle(
            color: isSelected ? purple : textSub, fontSize: 10,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal)),
      ]),
    );
  }
}