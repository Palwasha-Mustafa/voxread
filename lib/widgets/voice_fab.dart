import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

// ─────────────────────────────────────────────────────────────────────────────
// VoiceFAB — Floating mic button (har screen ke bottom par)
// Usage:
//   VoiceFAB(
//     onResult: (words) {
//       // words mein voice command hoga — handle karo
//     },
//   )
// ─────────────────────────────────────────────────────────────────────────────

class VoiceFAB extends StatefulWidget {
  final Function(String words) onResult;
  final VoidCallback? onListenStart;
  final VoidCallback? onListenStop;
  final double size;

  const VoiceFAB({
    super.key,
    required this.onResult,
    this.onListenStart,
    this.onListenStop,
    this.size = 58,
  });

  @override
  State<VoiceFAB> createState() => _VoiceFABState();
}

class _VoiceFABState extends State<VoiceFAB>
    with SingleTickerProviderStateMixin {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  static const Color _purple = Color(0xFF6C63FF);
  static const Color _coral  = Color(0xFFFF6584);

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _speech.stop();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_isListening) {
      await _speech.stop();
      _pulseController.stop();
      setState(() => _isListening = false);
      widget.onListenStop?.call();
    } else {
      bool available = await _speech.initialize(
        onError: (_) {
          if (mounted) {
            _pulseController.stop();
            setState(() => _isListening = false);
            widget.onListenStop?.call();
          }
        },
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            if (mounted) {
              _pulseController.stop();
              setState(() => _isListening = false);
              widget.onListenStop?.call();
            }
          }
        },
      );

      if (available) {
        setState(() => _isListening = true);
        _pulseController.repeat(reverse: true);
        widget.onListenStart?.call();

        _speech.listen(
          onResult: (result) {
            if (result.finalResult) {
              widget.onResult(result.recognizedWords);
              if (mounted) {
                _pulseController.stop();
                setState(() => _isListening = false);
                widget.onListenStop?.call();
              }
            }
          },
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 4),
          partialResults: false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggle,
      child: AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _isListening ? _pulseAnimation.value : 1.0,
            child: child,
          );
        },
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _isListening ? _coral : _purple,
            boxShadow: [
              BoxShadow(
                color: (_isListening ? _coral : _purple).withOpacity(0.45),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(
            _isListening ? Icons.mic : Icons.mic_none,
            color: Colors.white,
            size: widget.size * 0.42,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// VoiceMicButton — Chhota inline mic (TextField suffix icon ke liye)
// Usage:
//   suffixIcon: VoiceMicButton(
//     field: 'email',
//     isListening: _isListening,
//     activeField: _activeField,
//     onTap: () => _isListening ? _stopListening() : _startListening('email'),
//   )
// ─────────────────────────────────────────────────────────────────────────────

class VoiceMicButton extends StatelessWidget {
  final String field;
  final bool isListening;
  final String activeField;
  final VoidCallback onTap;

  const VoiceMicButton({
    super.key,
    required this.field,
    required this.isListening,
    required this.activeField,
    required this.onTap,
  });

  static const Color _purple = Color(0xFF6C63FF);

  bool get _isActive => isListening && activeField == field;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(6),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _isActive ? _purple : _purple.withOpacity(0.15),
        ),
        child: Icon(
          _isActive ? Icons.mic : Icons.mic_none,
          color: Colors.white,
          size: 18,
        ),
      ),
    );
  }
}