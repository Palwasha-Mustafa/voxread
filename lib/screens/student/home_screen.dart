import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/voice_fab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int    _currentIndex = 0;
  String _userName     = '';
  bool   _isLoading    = true;

  // ─── Colors ────────────────────────────────────────────────────────────────
  static const Color bgPrimary = Color(0xFF1A1A2E);
  static const Color bgCard    = Color(0xFF16213E);
  static const Color purple    = Color(0xFF6C63FF);
  static const Color teal      = Color(0xFF00C9A7);
  static const Color coral     = Color(0xFFFF6584);
  static const Color textSub   = Color(0xFFB0B0D0);
  static const Color textHint  = Color(0xFF5A5A7A);
  static const Color divider   = Color(0xFF3A3A5C);

  @override
  void initState() {
    super.initState();
    _loadUserName();
  }

  Future<void> _loadUserName() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        if (doc.exists) {
          setState(() {
            _userName =
                doc['name']?.toString().split(' ').first ?? 'Student';
          });
        }
      }
    } catch (_) {
      _userName = 'Student';
    } finally {
      setState(() => _isLoading = false);
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning,';
    if (hour < 17) return 'Good afternoon,';
    return 'Good evening,';
  }

  // ─── VoiceFAB handler — voice navigation ───────────────────────────────────
  void _handleVoiceCommand(String words) {
    final command = words.toLowerCase().trim();

    if (command.contains('upload')) {
      Navigator.pushNamed(context, '/upload');
    } else if (command.contains('notebook') || command.contains('notes')) {
      Navigator.pushNamed(context, '/notebook');
    } else if (command.contains('assignment')) {
      Navigator.pushNamed(context, '/assignments');
    } else if (command.contains('group') || command.contains('study')) {
      Navigator.pushNamed(context, '/group-study');
    } else if (command.contains('history') || command.contains('recent')) {
      Navigator.pushNamed(context, '/history');
    } else if (command.contains('reader') || command.contains('read') ||
        command.contains('continue')) {
      Navigator.pushNamed(context, '/reader');
    } else if (command.contains('resource')) {
      Navigator.pushNamed(context, '/resources');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const Icon(Icons.mic_off, color: Colors.white, size: 16),
          const SizedBox(width: 8),
          const Expanded(
              child: Text(
                  'Try: "upload", "notebook", "assignments", "study group"')),
        ]),
        backgroundColor: purple.withOpacity(0.85),
        behavior: SnackBarBehavior.floating,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgPrimary,
      floatingActionButton: VoiceFAB(
        onResult: _handleVoiceCommand,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomNav(),
      body: SafeArea(
        child: _isLoading
            ? const Center(
          child: CircularProgressIndicator(color: purple),
        )
            : SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              _buildTopBar(),
              const SizedBox(height: 18),
              _buildSearchBar(),
              const SizedBox(height: 18),
              _buildStatsRow(),
              const SizedBox(height: 24),
              _buildSectionHeader('Continue Reading', onTap: () {
                Navigator.pushNamed(context, '/history');
              }),
              const SizedBox(height: 12),
              _buildContinueReadingCard(),
              const SizedBox(height: 24),
              _buildSectionHeader('Quick Actions'),
              const SizedBox(height: 12),
              _buildQuickActionsGrid(),
              const SizedBox(height: 24),
              _buildSectionHeader('Recent Files', onTap: () {
                Navigator.pushNamed(context, '/history');
              }),
              const SizedBox(height: 12),
              _buildRecentFiles(),
              // Voice hint
              const SizedBox(height: 16),
              Center(
                child: Text(
                  '🎤  Say "upload", "notebook", or "assignments"',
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
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_greeting(),
                  style: const TextStyle(color: textSub, fontSize: 13)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    _userName.isEmpty ? 'Student' : _userName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 6),
                  const Text('👋', style: TextStyle(fontSize: 18)),
                ],
              ),
            ],
          ),
        ),
        // Notification Bell
        Stack(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: bgCard,
                  border: Border.all(color: divider)),
              child: const Icon(Icons.notifications_outlined,
                  color: textSub, size: 20),
            ),
            Positioned(
              top: 4, right: 4,
              child: Container(
                width: 10, height: 10,
                decoration: BoxDecoration(
                    color: coral,
                    shape: BoxShape.circle,
                    border: Border.all(color: bgPrimary, width: 1.5)),
              ),
            ),
          ],
        ),
        const SizedBox(width: 10),
        // Avatar
        Container(
          width: 40, height: 40,
          decoration: const BoxDecoration(
              shape: BoxShape.circle, color: purple),
          child: Center(
            child: Text(
              _userName.isNotEmpty ? _userName[0].toUpperCase() : 'S',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Search Bar ─────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
          color: bgCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: divider)),
      child: Row(
        children: [
          const Icon(Icons.search, color: textHint, size: 18),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('Search books, assignments...',
                style: TextStyle(color: textHint, fontSize: 14)),
          ),
          // Voice search button
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, '/upload'),
            child: Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                  color: purple.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.mic_none, color: purple, size: 16),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Stats Row ──────────────────────────────────────────────────────────────
  Widget _buildStatsRow() {
    final stats = [
      {'label': 'Books Read', 'value': '12', 'color': purple},
      {'label': 'Pending',    'value': '3',  'color': teal},
      {'label': 'Progress',   'value': '85%','color': coral},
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
            child: Column(
              children: [
                Text(s['value'] as String,
                    style: TextStyle(
                        color: s['color'] as Color,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(s['label'] as String,
                    style: const TextStyle(color: textSub, fontSize: 11)),
              ],
            ),
          ),
        );
      }),
    );
  }

  // ─── Section Header ─────────────────────────────────────────────────────────
  Widget _buildSectionHeader(String title, {VoidCallback? onTap}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold)),
        if (onTap != null)
          GestureDetector(
            onTap: onTap,
            child: const Text('See all',
                style: TextStyle(color: purple, fontSize: 13)),
          ),
      ],
    );
  }

  // ─── Continue Reading Card ───────────────────────────────────────────────────
  Widget _buildContinueReadingCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6C63FF), Color(0xFF534AB7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 52, height: 68,
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.menu_book_rounded,
                color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Introduction to Psychology',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text('Chapter 4 — Memory & Cognition',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.75), fontSize: 12)),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: 0.62,
                    backgroundColor: Colors.white.withOpacity(0.2),
                    valueColor:
                    const AlwaysStoppedAnimation<Color>(Colors.white),
                    minHeight: 5,
                  ),
                ),
                const SizedBox(height: 5),
                Text('62% completed',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.7), fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, '/reader'),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle),
              child: const Icon(Icons.play_arrow_rounded,
                  color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Quick Actions Grid ──────────────────────────────────────────────────────
  Widget _buildQuickActionsGrid() {
    final actions = [
      {'label': 'Upload',      'sub': 'PDF / Image',    'icon': Icons.upload_file_rounded,  'color': purple, 'route': '/upload'},
      {'label': 'Notebook',    'sub': 'My notes',       'icon': Icons.note_alt_outlined,    'color': teal,   'route': '/notebook'},
      {'label': 'Assignments', 'sub': '3 due soon',     'icon': Icons.assignment_outlined,  'color': coral,  'route': '/assignments'},
      {'label': 'Study Group', 'sub': '2 active rooms', 'icon': Icons.group_outlined,       'color': purple, 'route': '/group-study'},
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 2.4,
      children: actions.map((a) {
        final color = a['color'] as Color;
        return GestureDetector(
          onTap: () => Navigator.pushNamed(context, a['route'] as String),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
                color: bgCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: divider)),
            child: Row(
              children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                      color: color.withOpacity(0.13),
                      borderRadius: BorderRadius.circular(10)),
                  child: Icon(a['icon'] as IconData, color: color, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(a['label'] as String,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(a['sub'] as String,
                          style: const TextStyle(color: textSub, fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ─── Recent Files ────────────────────────────────────────────────────────────
  Widget _buildRecentFiles() {
    final files = [
      {'name': 'Data Structures — Chapter 7.pdf', 'meta': '2 hours ago · 45 pages',  'icon': Icons.picture_as_pdf_rounded, 'color': coral},
      {'name': 'Biology Diagram — Cell Division.jpg', 'meta': 'Yesterday · Image file', 'icon': Icons.image_outlined,         'color': teal},
    ];

    return Column(
      children: files.map((f) {
        final color = f['color'] as Color;
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: bgCard,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: divider)),
          child: Row(
            children: [
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(
                    color: color.withOpacity(0.13),
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(f['icon'] as IconData, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(f['name'] as String,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 3),
                    Text(f['meta'] as String,
                        style: const TextStyle(color: textSub, fontSize: 11)),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/reader'),
                child: Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(
                      color: purple.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.play_arrow_rounded,
                      color: Colors.white, size: 16),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ─── Bottom Navigation Bar ───────────────────────────────────────────────────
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
            _buildNavItem(Icons.home_rounded, 'Home', 0),
            _buildNavItem(Icons.search_rounded, 'Search', 1),
            const SizedBox(width: 48),
            _buildNavItem(Icons.library_books_outlined, 'Library', 3),
            _buildNavItem(Icons.person_outline_rounded, 'Profile', 4),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() => _currentIndex = index);
        if (index == 3) Navigator.pushNamed(context, '/history');
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: isSelected ? purple : textHint, size: 22),
          const SizedBox(height: 3),
          Text(label,
              style: TextStyle(
                  color: isSelected ? purple : textHint,
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal)),
        ],
      ),
    );
  }
}