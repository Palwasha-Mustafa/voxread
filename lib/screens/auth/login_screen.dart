import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/voice_fab.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController    = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible   = false;
  bool _isLoading           = false;

  // Voice (inline fields)
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool   _isListening = false;
  String _activeField = '';

  // ─── Colors ────────────────────────────────────────────────────────────────
  static const Color _bg      = Color(0xFF1A1A2E);
  static const Color _card    = Color(0xFF16213E);
  static const Color _purple  = Color(0xFF6C63FF);
  static const Color _textSub = Color(0xFFB0B0D0);
  static const Color _hint    = Color(0xFF5A5A7A);

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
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
            if (field == 'email') {
              _emailController.text =
                  result.recognizedWords.replaceAll(' ', '').toLowerCase();
            } else if (field == 'password') {
              _passwordController.text = result.recognizedWords;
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

  // ─── VoiceFAB handler — voice se navigate/login ────────────────────────────
  void _handleVoiceCommand(String words) {
    final command = words.toLowerCase().trim();

    if (command.contains('login') || command.contains('sign in')) {
      _login();
    } else if (command.contains('signup') ||
        command.contains('sign up') ||
        command.contains('register') ||
        command.contains('create account')) {
      Navigator.pushNamed(context, '/signup');
    } else if (command.contains('forgot') || command.contains('password')) {
      // Forgot password — future
      _showError('Forgot password feature coming soon.');
    } else {
      _showError('Voice command not recognized. Try: "login" or "sign up".');
    }
  }

  // ─── Firebase Login ─────────────────────────────────────────────────────────
  void _login() async {
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty) {
      _showError('Please fill all fields');
      return;
    }
    setState(() => _isLoading = true);
    try {
      UserCredential userCredential =
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email:    _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .get();

      if (!userDoc.exists) {
        _showError('Account not found. Please sign up first.');
        await FirebaseAuth.instance.signOut();
        setState(() => _isLoading = false);
        return;
      }

      String role   = userDoc['role']   ?? 'student';
      String status = userDoc['status'] ?? 'approved';

      if (role == 'teacher' && status == 'pending') {
        _showError(
            'Your teacher account is under review. Please wait for admin approval.');
        await FirebaseAuth.instance.signOut();
        setState(() => _isLoading = false);
        return;
      }

      setState(() => _isLoading = false);

      if (role == 'student') {
        Navigator.pushReplacementNamed(context, '/student-home');
      } else if (role == 'teacher' && status == 'approved') {
        Navigator.pushReplacementNamed(context, '/teacher-dashboard');
      }
    } on FirebaseAuthException catch (e) {
      setState(() => _isLoading = false);
      if (e.code == 'user-not-found') {
        _showError('No account found with this email. Please sign up.');
      } else if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        _showError('Incorrect password. Please try again.');
      } else if (e.code == 'invalid-email') {
        _showError('Invalid email format.');
      } else if (e.code == 'too-many-requests') {
        _showError('Too many attempts. Please try after some time.');
      } else {
        _showError('Login failed. Please try again.');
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
              const SizedBox(height: 48),

              // ── Header ──────────────────────────────────────────────────────
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 80, height: 80,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: _purple,
                      ),
                      child: const Icon(Icons.record_voice_over,
                          size: 40, color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    const Text('Welcome Back!',
                        style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white)),
                    const SizedBox(height: 8),
                    const Text('Login to continue your learning journey',
                        style: TextStyle(fontSize: 14, color: _textSub),
                        textAlign: TextAlign.center),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // ── Email ───────────────────────────────────────────────────────
              const Text('Email',
                  style: TextStyle(fontSize: 14, color: _textSub,
                      fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Enter your email',
                  hintStyle: const TextStyle(color: _hint),
                  prefixIcon: const Icon(Icons.email_outlined, color: _purple),
                  suffixIcon: VoiceMicButton(
                    field: 'email',
                    isListening: _isListening,
                    activeField: _activeField,
                    onTap: () => _isListening && _activeField == 'email'
                        ? _stopListening()
                        : _startListening('email'),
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
              const SizedBox(height: 20),

              // ── Password ────────────────────────────────────────────────────
              const Text('Password',
                  style: TextStyle(fontSize: 14, color: _textSub,
                      fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              TextField(
                controller: _passwordController,
                obscureText: !_isPasswordVisible,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Enter your password',
                  hintStyle: const TextStyle(color: _hint),
                  prefixIcon: const Icon(Icons.lock_outline, color: _purple),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      VoiceMicButton(
                        field: 'password',
                        isListening: _isListening,
                        activeField: _activeField,
                        onTap: () =>
                        _isListening && _activeField == 'password'
                            ? _stopListening()
                            : _startListening('password'),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: Icon(
                          _isPasswordVisible
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: _purple,
                        ),
                        onPressed: () => setState(
                                () => _isPasswordVisible = !_isPasswordVisible),
                      ),
                    ],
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

              // ── Listening indicator ─────────────────────────────────────────
              if (_isListening)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(children: [
                    const Icon(Icons.graphic_eq, color: _purple, size: 16),
                    const SizedBox(width: 6),
                    Text('Listening for $_activeField...',
                        style: const TextStyle(color: _purple, fontSize: 13)),
                  ]),
                ),

              const SizedBox(height: 12),

              // ── Forgot Password ─────────────────────────────────────────────
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {},
                  child: const Text('Forgot Password?',
                      style: TextStyle(color: _purple, fontSize: 13)),
                ),
              ),
              const SizedBox(height: 24),

              // ── Login Button — VoxReadButton ────────────────────────────────
              VoxReadButton(
                label: 'Login',
                onPressed: _login,
                isLoading: _isLoading,
              ),
              const SizedBox(height: 24),

              // ── Signup link ─────────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Don't have an account? ",
                      style: TextStyle(color: _textSub)),
                  GestureDetector(
                    onTap: () => Navigator.pushNamed(context, '/signup'),
                    child: const Text('Sign Up',
                        style: TextStyle(
                            color: _purple, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),

              // ── Voice hint ──────────────────────────────────────────────────
              const SizedBox(height: 20),
              Center(
                child: Text(
                  '🎤  Say "login" or "sign up" to continue',
                  style: TextStyle(
                    color: _purple.withOpacity(0.6),
                    fontSize: 12,
                  ),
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