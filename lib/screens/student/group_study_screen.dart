import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/group_model.dart';
import '../../services/group_service.dart';
import '../../widgets/voice_fab.dart';
import '../../widgets/custom_button.dart';

class GroupStudyScreen extends StatefulWidget {
  const GroupStudyScreen({super.key});

  @override
  State<GroupStudyScreen> createState() => _GroupStudyScreenState();
}

class _GroupStudyScreenState extends State<GroupStudyScreen>
    with SingleTickerProviderStateMixin {
  // ─── Colors ────────────────────────────────────────────────────────────────
  static const Color bgPrimary = Color(0xFF1A1A2E);
  static const Color bgCard    = Color(0xFF16213E);
  static const Color purple    = Color(0xFF6C63FF);
  static const Color teal      = Color(0xFF00C9A7);
  static const Color coral     = Color(0xFFFF6584);
  static const Color textSub   = Color(0xFFB0B0D0);
  static const Color divider   = Color(0xFF3A3A5C);

  late TabController _tabController;
  String? _uid;
  String  _userName = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadUser();
  }

  Future<void> _loadUser() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _uid = uid;
    final doc = await FirebaseFirestore.instance
        .collection('users').doc(uid).get();
    if (doc.exists) setState(() => _userName = doc['name'] ?? 'Student');
  }

  @override
  void dispose() { _tabController.dispose(); super.dispose(); }

  // ─── Voice Handler ──────────────────────────────────────────────────────────
  void _handleVoiceCommand(String words) {
    final cmd = words.toLowerCase().trim();
    if (cmd.contains('my group') || cmd.contains('joined')) {
      _tabController.animateTo(0);
    } else if (cmd.contains('all') || cmd.contains('discover')) {
      _tabController.animateTo(1);
    } else if (cmd.contains('create') || cmd.contains('new group')) {
      _showCreateGroupDialog();
    } else if (cmd.contains('back')) {
      Navigator.pop(context);
    }
  }

  void _showCreateGroupDialog() {
    final nameCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Create Study Group',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: nameCtrl,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Group name',
            hintStyle: const TextStyle(color: Color(0xFF5A5A7A)),
            filled: true, fillColor: bgPrimary,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: textSub)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: purple, elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              await GroupService.createGroup(
                name: nameCtrl.text.trim(),
                creatorName: _userName,
              );
              if (mounted) Navigator.pop(ctx);
            },
            child: const Text('Create',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgPrimary,
      floatingActionButton: VoiceFAB(onResult: _handleVoiceCommand),
      appBar: AppBar(
        backgroundColor: bgPrimary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Study Groups',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: purple),
            onPressed: _showCreateGroupDialog,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: purple,
          labelColor: purple,
          unselectedLabelColor: textSub,
          tabs: const [Tab(text: 'My Groups'), Tab(text: 'All Groups')],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildGroupList(myGroups: true),
          _buildGroupList(myGroups: false),
        ],
      ),
    );
  }

  Widget _buildGroupList({required bool myGroups}) {
    final stream = myGroups
        ? GroupService.getMyGroups()
        : GroupService.getAllGroups();

    return StreamBuilder<List<GroupModel>>(
      stream: stream,
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: purple));
        }
        final groups = snap.data ?? [];
        if (groups.isEmpty) {
          return _buildEmpty(myGroups
              ? 'You haven\'t joined any group yet'
              : 'No groups available');
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: groups.length,
          itemBuilder: (_, i) => _buildGroupCard(groups[i], myGroups),
        );
      },
    );
  }

  Widget _buildGroupCard(GroupModel group, bool isMine) {
    final joined = _uid != null && group.isMember(_uid!);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: joined ? purple.withOpacity(0.4) : divider),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
                color: purple.withOpacity(0.13), shape: BoxShape.circle),
            child: const Icon(Icons.group, color: purple, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(group.name,
                  style: const TextStyle(color: Colors.white, fontSize: 14,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text('${group.memberCount} members · By ${group.createdByName}',
                  style: const TextStyle(color: textSub, fontSize: 11)),
            ]),
          ),
          if (joined)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                  color: teal.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6)),
              child: const Text('Joined',
                  style: TextStyle(color: teal, fontSize: 11)),
            ),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          if (!joined)
            Expanded(
              child: VoxReadButton(
                label: 'Join Group',
                onPressed: () => GroupService.joinGroup(group.id),
                height: 40,
              ),
            ),
          if (joined) ...[
            Expanded(
              child: VoxReadButton(
                label: 'Open Chat',
                onPressed: () => _openChat(group),
                height: 40,
                icon: Icons.chat_bubble_outline,
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: () => GroupService.leaveGroup(group.id),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                    border: Border.all(color: coral.withOpacity(0.5)),
                    borderRadius: BorderRadius.circular(10)),
                child: const Text('Leave',
                    style: TextStyle(color: coral, fontSize: 13)),
              ),
            ),
          ],
        ]),
      ]),
    );
  }

  void _openChat(GroupModel group) {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => _GroupChatScreen(
          group: group, uid: _uid!, userName: _userName),
    ));
  }

  Widget _buildEmpty(String msg) {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(Icons.group_outlined,
            color: textSub.withOpacity(0.3), size: 72),
        const SizedBox(height: 16),
        Text(msg, style: const TextStyle(color: textSub, fontSize: 15),
            textAlign: TextAlign.center),
      ]),
    );
  }
}

// ─── Group Chat Screen ────────────────────────────────────────────────────────
class _GroupChatScreen extends StatefulWidget {
  final GroupModel group;
  final String uid;
  final String userName;

  const _GroupChatScreen({
    required this.group,
    required this.uid,
    required this.userName,
  });

  @override
  State<_GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<_GroupChatScreen> {
  static const Color bgPrimary = Color(0xFF1A1A2E);
  static const Color bgCard    = Color(0xFF16213E);
  static const Color purple    = Color(0xFF6C63FF);
  static const Color textSub   = Color(0xFFB0B0D0);
  static const Color divider   = Color(0xFF3A3A5C);

  final _msgCtrl = TextEditingController();

  void _sendMessage() {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    GroupService.sendMessage(
      groupId:    widget.group.id,
      senderName: widget.userName,
      message:    text,
    );
    _msgCtrl.clear();
  }

  void _handleVoiceMessage(String words) {
    if (words.trim().isEmpty) return;
    GroupService.sendMessage(
      groupId:    widget.group.id,
      senderName: widget.userName,
      message:    words.trim(),
    );
  }

  @override
  void dispose() { _msgCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgPrimary,
      floatingActionButton: VoiceFAB(onResult: _handleVoiceMessage),
      appBar: AppBar(
        backgroundColor: bgPrimary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.group.name,
              style: const TextStyle(color: Colors.white,
                  fontSize: 15, fontWeight: FontWeight.bold)),
          Text('${widget.group.memberCount} members',
              style: const TextStyle(color: textSub, fontSize: 11)),
        ]),
      ),
      body: Column(children: [
        Expanded(
          child: StreamBuilder<List<GroupMessageModel>>(
            stream: GroupService.getMessages(widget.group.id),
            builder: (ctx, snap) {
              final msgs = snap.data ?? [];
              if (msgs.isEmpty) {
                return const Center(
                  child: Text('No messages yet. Say something!',
                      style: TextStyle(color: textSub)),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: msgs.length,
                itemBuilder: (_, i) => _buildMessage(msgs[i]),
              );
            },
          ),
        ),

        // Voice hint
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Text('🎤 Tap mic to send a voice message',
              style: TextStyle(color: purple.withOpacity(0.6), fontSize: 11),
              textAlign: TextAlign.center),
        ),

        // Input
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          color: bgCard,
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _msgCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Type or use mic...',
                  hintStyle: const TextStyle(color: Color(0xFF5A5A7A)),
                  filled: true, fillColor: bgPrimary,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: _sendMessage,
              child: Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                    color: purple, shape: BoxShape.circle),
                child: const Icon(Icons.send_rounded,
                    color: Colors.white, size: 20),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _buildMessage(GroupMessageModel msg) {
    final isMe = msg.senderUid == widget.uid;
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.72),
        decoration: BoxDecoration(
          color: isMe ? purple : bgCard,
          borderRadius: BorderRadius.only(
            topLeft:     const Radius.circular(16),
            topRight:    const Radius.circular(16),
            bottomLeft:  Radius.circular(isMe ? 16 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 16),
          ),
          border: isMe ? null : Border.all(color: divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe)
              Text(msg.senderName,
                  style: const TextStyle(
                      color: purple, fontSize: 11, fontWeight: FontWeight.w600)),
            if (!isMe) const SizedBox(height: 4),
            Text(msg.message,
                style: TextStyle(
                    color: isMe ? Colors.white : Colors.white,
                    fontSize: 13, height: 1.4)),
          ],
        ),
      ),
    );
  }
}