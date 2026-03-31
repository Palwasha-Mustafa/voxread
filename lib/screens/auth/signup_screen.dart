import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/voice_fab.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _nameController            = TextEditingController();
  final _emailController           = TextEditingController();
  final _passwordController        = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _institutionController     = TextEditingController();
  final _employeeIdController      = TextEditingController();

  bool   _isPasswordVisible        = false;
  bool   _isConfirmPasswordVisible = false;
  bool   _isLoading                = false;
  String _selectedRole             = 'student';

  // Voice (inline fields)
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool   _isListening = false;
  String _activeField = '';

  // ─── Colors ────────────────────────────────────────────────────────────────
  static const Color _bg      = Color(0xFF1A1A2E);
  static const Color _card    = Color(0xFF16213E);
  static const Color _purple  = Color(0xFF6C63FF);
  static const Color _teal    = Color(0xFF00C9A7);
  static const Color _textSub = Color(0xFFB0B0D0);
  static const Color _hint    = Color(0xFF5A5A7A);
  static const Color _divider = Color(0xFF3A3A5C);

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _institutionController.dispose();
    _employeeIdController.dispose();
    super.dispose();
  }

  // ─── Voice (inline field mic) ───────────────────────────────────────────────
  void _startListening(String field) async {
    bool available = await _speech.initialize(
      onError: (_) => setState(() => _isListening = false),
    );
    if (available) {
      setState(() { _isListening = true; _activeField = field; });
      _speech.listen(
        onResult: (result) {
          setState(() {
            switch (field) {
              case 'name':
                _nameController.text = result.recognizedWords;
                break;
              case 'email':
                _emailController.text =
                    result.recognizedWords.replaceAll(' ', '').toLowerCase();
                break;
              case 'institution':
                _institutionController.text = result.recognizedWords;
                break;
              case 'employeeId':
                _employeeIdController.text = result.recognizedWords;
                break;
            }
          });
        },
      );
    }
  }

  void _stopListening() {
    _speech.stop();
    setState(() { _isListening = false; _activeField = ''; });
  }

  // ─── VoiceFAB handler ───────────────────────────────────────────────────────
  void _handleVoiceCommand(String words) {
    final command = words.toLowerCase().trim();

    if (command.contains('student')) {
      setState(() => _selectedRole = 'student');
    } else if (command.contains('teacher')) {
      setState(() => _selectedRole = 'teacher');
    } else if (command.contains('signup') ||
        command.contains('sign up') ||
        command.contains('register') ||
        command.contains('create')) {
      _signup();
    } else if (command.contains('login') || command.contains('back')) {
      Navigator.pushReplacementNamed(context, '/login');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const Icon(Icons.mic_off, color: Colors.white, size: 16),
          const SizedBox(width: 8),
          const Text('Try: "student", "teacher", or "sign up"'),
        ]),
        backgroundColor: _purple.withOpacity(0.8),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    }
  }

  // ─── Validation ─────────────────────────────────────────────────────────────
  String? _validate() {
    if (_nameController.text.trim().isEmpty)  return 'Please enter your name';
    if (_emailController.text.trim().isEmpty) return 'Please enter your email';
    if (!_emailController.text.contains('@') ||
        !_emailController.text.contains('.')) return 'Please enter a valid email';
    if (_passwordController.text.length < 6)
      return 'Password must be at least 6 characters';
    if (_passwordController.text != _confirmPasswordController.text)
      return 'Passwords do not match';
    if (_selectedRole == 'teacher') {
      if (_institutionController.text.trim().isEmpty)
        return 'Please enter your institution name';
      if (_employeeIdController.text.trim().isEmpty)
        return 'Please enter your employee ID';
    }
    return null;
  }

  // ─── Firebase Signup ────────────────────────────────────────────────────────
  void _signup() async {
    String? error = _validate();
    if (error != null) { _showError(error); return; }

    setState(() => _isLoading = true);
    try {
      UserCredential userCredential =
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email:    _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      Map<String, dynamic> userData = {
        'name':      _nameController.text.trim(),
        'email':     _emailController.text.trim(),
        'role':      _selectedRole,
        'status':    _selectedRole == 'teacher' ? 'pending' : 'approved',
        'createdAt': FieldValue.serverTimestamp(),
      };
      if (_selectedRole == 'teacher') {
        userData['institutionName'] = _institutionController.text.trim();
        userData['employeeId']      = _employeeIdController.text.trim();
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set(userData);

      setState(() => _isLoading = false);

      if (_selectedRole == 'teacher') {
        _showSuccess(
            'Account created! Please wait for admin approval before logging in.');
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) Navigator.pushReplacementNamed(context, '/login');
      } else {
        if (mounted) Navigator.pushReplacementNamed(context, '/student-home');
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _isLoading = false);
      if (e.code == 'email-already-in-use') {
        _showError('This email is already registered. Please login instead.');
      } else if (e.code == 'weak-password') {
        _showError('Password is too weak. Use at least 6 characters.');
      } else if (e.code == 'invalid-email') {
        _showError('Invalid email format.');
      } else {
        _showError('Signup failed. Please try again.');
      }
    }
  }

  // ─── Snackbars ──────────────────────────────────────────────────────────────
  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.error_outline, color: Colors.white),
        const SizedBox(width: 8),
        Expanded(child: Text(message)),
      ]),
      backgroundColor: const Color(0xFFFF6584),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.check_circle_outline, color: Colors.white),
        const SizedBox(width: 8),
        Expanded(child: Text(message)),
      ]),
      backgroundColor: _teal,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // ─── TextField builder ──────────────────────────────────────────────────────
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required String voiceField,
    bool isPassword = false,
    bool isPasswordVisible = false,
    VoidCallback? onVisibilityToggle,
    TextInputType keyboard = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 14, color: _textSub, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: isPassword && !isPasswordVisible,
          keyboardType: keyboard,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: _hint),
            prefixIcon: Icon(icon, color: _purple),
            suffixIcon: isPassword
                ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                VoiceMicButton(
                  field: voiceField,
                  isListening: _isListening,
                  activeField: _activeField,
                  onTap: () =>
                  _isListening && _activeField == voiceField
                      ? _stopListening()
                      : _startListening(voiceField),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: Icon(
                    isPasswordVisible
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: _purple,
                  ),
                  onPressed: onVisibilityToggle,
                ),
              ],
            )
                : VoiceMicButton(
              field: voiceField,
              isListening: _isListening,
              activeField: _activeField,
              onTap: () =>
              _isListening && _activeField == voiceField
                  ? _stopListening()
                  : _startListening(voiceField),
            ),
            filled: true,
            fillColor: _card,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _purple, width: 1.5)),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  // ─── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      // VoiceFAB — har screen par floating mic
      floatingActionButton: VoiceFAB(
        onResult: _handleVoiceCommand,
        onListenStart: () => setState(() {}),
        onListenStop:  () => setState(() {}),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 32),

              // ── Header ──────────────────────────────────────────────────────
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 80, height: 80,
                      decoration: const BoxDecoration(
                          shape: BoxShape.circle, color: _purple),
                      child: const Icon(Icons.record_voice_over,
                          size: 40, color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    const Text('Create Account',
                        style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
                    const SizedBox(height: 8),
                    const Text('Join VoxRead and start your journey',
                        style: TextStyle(fontSize: 14, color: _textSub)),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // ── Role Selector ───────────────────────────────────────────────
              const Text('I am a',
                  style: TextStyle(
                      fontSize: 14, color: _textSub, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                    color: _card, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: ['student', 'teacher'].map((role) {
                    final isSelected = _selectedRole == role;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedRole = role),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: isSelected ? _purple : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                role == 'student' ? Icons.school : Icons.person,
                                color: isSelected ? Colors.white : _textSub,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                role == 'student' ? 'Student' : 'Teacher',
                                style: TextStyle(
                                  color: isSelected ? Colors.white : _textSub,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 20),

              // ── Listening indicator ─────────────────────────────────────────
              if (_isListening)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(children: [
                    const Icon(Icons.graphic_eq, color: _purple, size: 16),
                    const SizedBox(width: 6),
                    Text('Listening for $_activeField...',
                        style: const TextStyle(color: _purple, fontSize: 13)),
                  ]),
                ),

              // ── Common Fields ───────────────────────────────────────────────
              _buildTextField(
                controller: _nameController,
                label: 'Full Name', hint: 'Enter your full name',
                icon: Icons.person_outline, voiceField: 'name',
              ),
              _buildTextField(
                controller: _emailController,
                label: 'Email', hint: 'Enter your email',
                icon: Icons.email_outlined, voiceField: 'email',
                keyboard: TextInputType.emailAddress,
              ),
              _buildTextField(
                controller: _passwordController,
                label: 'Password', hint: 'Minimum 6 characters',
                icon: Icons.lock_outline, voiceField: 'password',
                isPassword: true, isPasswordVisible: _isPasswordVisible,
                onVisibilityToggle: () =>
                    setState(() => _isPasswordVisible = !_isPasswordVisible),
              ),
              _buildTextField(
                controller: _confirmPasswordController,
                label: 'Confirm Password', hint: 'Re-enter your password',
                icon: Icons.lock_outline, voiceField: 'confirmPassword',
                isPassword: true, isPasswordVisible: _isConfirmPasswordVisible,
                onVisibilityToggle: () => setState(
                        () => _isConfirmPasswordVisible = !_isConfirmPasswordVisible),
              ),

              // ── Teacher Extra Fields ────────────────────────────────────────
              if (_selectedRole == 'teacher') ...[
                const Divider(color: _divider),
                const SizedBox(height: 8),
                const Text('Teacher Verification',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _purple)),
                const SizedBox(height: 4),
                const Text('Your account will be reviewed before approval',
                    style: TextStyle(fontSize: 12, color: _textSub)),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _institutionController,
                  label: 'Institution Name', hint: 'e.g. Punjab University',
                  icon: Icons.school_outlined, voiceField: 'institution',
                ),
                _buildTextField(
                  controller: _employeeIdController,
                  label: 'Employee ID / Staff Code', hint: 'e.g. PU-2024-001',
                  icon: Icons.badge_outlined, voiceField: 'employeeId',
                ),
              ],

              // ── Signup Button — VoxReadButton ───────────────────────────────
              VoxReadButton(
                label: 'Create Account',
                onPressed: _signup,
                isLoading: _isLoading,
              ),
              const SizedBox(height: 20),

              // ── Login link ──────────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Already have an account? ',
                      style: TextStyle(color: _textSub)),
                  GestureDetector(
                    onTap: () =>
                        Navigator.pushReplacementNamed(context, '/login'),
                    child: const Text('Login',
                        style: TextStyle(
                            color: _purple, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),

              // ── Voice hint ──────────────────────────────────────────────────
              const SizedBox(height: 16),
              Center(
                child: Text(
                  '🎤  Say "student", "teacher", or "sign up"',
                  style: TextStyle(
                      color: _purple.withOpacity(0.6), fontSize: 12),
                ),
              ),
              const SizedBox(height: 80), // space for FAB
            ],
          ),
        ),
      ),
    );
  }
}