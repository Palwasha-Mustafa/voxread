import 'package:flutter/material.dart';
import '../../widgets/custom_button.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, dynamic>> _pages = [
    {
      'icon': Icons.mic,
      'title': 'Upload With Your Voice',
      'subtitle':
      'Simply say the command and upload your PDF, image or text file — no touch needed!',
      'color': const Color(0xFF6C63FF),
    },
    {
      'icon': Icons.headphones,
      'title': 'Listen & Learn',
      'subtitle':
      'App will start reading instantly — pause, resume, forward and rewind all by voice.',
      'color': const Color(0xFF00C9A7),
    },
    {
      'icon': Icons.offline_bolt,
      'title': 'Never Stop Learning',
      'subtitle':
      'No internet? No problem — keep studying in offline mode anytime, anywhere!',
      'color': const Color(0xFFFF6584),
    },
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  void _skip() {
    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: _skip,
                child: const Text(
                  'Skip',
                  style: TextStyle(
                    color: Color(0xFFB0B0D0),
                    fontSize: 16,
                  ),
                ),
              ),
            ),

            // Page content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() => _currentPage = index);
                },
                itemCount: _pages.length,
                itemBuilder: (context, index) {
                  final page = _pages[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Icon Circle
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: (page['color'] as Color).withOpacity(0.15),
                            border: Border.all(
                              color: page['color'] as Color,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            page['icon'] as IconData,
                            size: 70,
                            color: page['color'] as Color,
                          ),
                        ),
                        const SizedBox(height: 48),

                        // Title
                        Text(
                          page['title'] as String,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Subtitle
                        Text(
                          page['subtitle'] as String,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Color(0xFFB0B0D0),
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Dots indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                    (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentPage == index ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    color: _currentPage == index
                        ? _pages[_currentPage]['color'] as Color
                        : const Color(0xFF3A3A5C),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Next / Get Started — VoxReadButton use kar rahe hain
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: VoxReadButton(
                label: _currentPage == _pages.length - 1
                    ? 'Get Started'
                    : 'Next',
                onPressed: _nextPage,
                // color changes per slide — custom color pass kar rahe
                customColor: _pages[_currentPage]['color'] as Color,
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}