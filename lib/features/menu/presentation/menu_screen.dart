import 'dart:math';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> with TickerProviderStateMixin {
  late AnimationController _blinkController;
  late AnimationController _glowController;
  late AnimationController _scanlineController;
  late AnimationController _dotController;

  @override
  void initState() {
    super.initState();

    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _scanlineController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();

    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _blinkController.dispose();
    _glowController.dispose();
    _scanlineController.dispose();
    _dotController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF04040F),
      body: Stack(
        children: [
          CustomPaint(
            painter: _GridPainter(),
            size: Size.infinite,
            child: Container(),
          ),
          AnimatedBuilder(
            animation: _scanlineController,
            builder: (context, _) => CustomPaint(
              painter: _ScanlinePainter(_scanlineController.value),
              size: Size.infinite,
              child: Container(),
            ),
          ),
          const Positioned(top: 24, left: 24, child: _CornerWidget(flipX: false, flipY: false)),
          const Positioned(top: 24, right: 24, child: _CornerWidget(flipX: true, flipY: false)),
          const Positioned(bottom: 24, left: 24, child: _CornerWidget(flipX: false, flipY: true)),
          const Positioned(bottom: 24, right: 24, child: _CornerWidget(flipX: true, flipY: true)),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildTopDots(),
                const SizedBox(height: 32),
                AnimatedBuilder(
                  animation: _glowController,
                  builder: (context, _) {
                    final glow = 0.7 + 0.3 * _glowController.value;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        Text(
                          'PAC-MAN',
                          style: TextStyle(
                            fontSize: 88,
                            fontFamily: 'Courier',
                            fontWeight: FontWeight.w900,
                            letterSpacing: 10,
                            foreground: Paint()
                              ..style = PaintingStyle.stroke
                              ..strokeWidth = 12
                              ..color = const Color(0xFFFFD700).withOpacity(0.15 * glow)
                              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
                          ),
                        ),
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [Color(0xFFFFE55C), Color(0xFFFF9A00), Color(0xFFFFE55C)],
                            stops: [0.0, 0.5, 1.0],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ).createShader(bounds),
                          child: Text(
                            'PAC-MAN',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 88,
                              fontFamily: 'Courier',
                              fontWeight: FontWeight.w900,
                              letterSpacing: 10,
                              shadows: [
                                Shadow(
                                  color: const Color(0xFFFFD700).withOpacity(glow),
                                  blurRadius: 28 * glow,
                                ),
                                Shadow(
                                  color: const Color(0xFFFF6600).withOpacity(0.6),
                                  blurRadius: 50,
                                ),
                                Shadow(
                                  color: const Color(0xFF00EEFF).withOpacity(0.25 * glow),
                                  blurRadius: 40,
                                  offset: const Offset(4, 4),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildDividerLine(isLeft: true),
                    const SizedBox(width: 14),
                    const Text(
                      'A R C A D E   E D I T I O N',
                      style: TextStyle(
                        color: Color(0xFF00EEFF),
                        fontSize: 12,
                        letterSpacing: 4,
                        fontFamily: 'Courier',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 14),
                    _buildDividerLine(isLeft: false),
                  ],
                ),
                const SizedBox(height: 72),
                AnimatedBuilder(
                  animation: _blinkController,
                  builder: (context, _) {
                    return Opacity(
                      opacity: 0.35 + 0.65 * _blinkController.value,
                      child: GestureDetector(
                        onTap: () => context.go('/game'),
                        child: AnimatedBuilder(
                          animation: _glowController,
                          builder: (context, _) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 16),
                              decoration: BoxDecoration(
                                border: Border.all(color: const Color(0xFFFFD700), width: 2),
                                color: const Color(0xFFFFD700).withOpacity(0.07),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFFFD700).withOpacity(
                                        0.25 * (0.5 + 0.5 * _glowController.value)),
                                    blurRadius: 24,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedBuilder(
                                    animation: _dotController,
                                    builder: (context, _) => CustomPaint(
                                      painter: _PacmanIconPainter(_dotController.value),
                                      size: const Size(22, 22),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  const Text(
                                    'INSERT COIN TO PLAY',
                                    style: TextStyle(
                                      color: Color(0xFFFFD700),
                                      fontSize: 20,
                                      fontFamily: 'Courier',
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 3,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 52),
                _CyberpunkButton(
                  label: 'SETTINGS',
                  icon: '?',
                  onTap: () => context.go('/settings'),
                  glowController: _glowController,
                  color: const Color(0xFF00EEFF),
                ),
                const SizedBox(height: 48),
                _buildScoreStrip(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(11, (i) {
        return AnimatedBuilder(
          animation: _dotController,
          builder: (context, _) {
            final isActive = (i % 3 == ((_dotController.value * 3).floor() % 3));
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 5),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isActive
                    ? const Color(0xFFFFD700)
                    : const Color(0xFFFFD700).withOpacity(0.25),
                boxShadow: isActive
                    ? [const BoxShadow(color: Color(0xFFFFD700), blurRadius: 8, spreadRadius: 1)]
                    : null,
              ),
            );
          },
        );
      }),
    );
  }

  Widget _buildDividerLine({required bool isLeft}) {
    return Container(
      width: 80,
      height: 1.5,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isLeft
              ? [Colors.transparent, const Color(0xFF00EEFF)]
              : [const Color(0xFF00EEFF), Colors.transparent],
        ),
      ),
    );
  }

  Widget _buildScoreStrip() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildScoreItem('HIGH SCORE', '00000'),
        const SizedBox(width: 48),
        _buildScoreItem('CREDIT', '00'),
      ],
    );
  }

  Widget _buildScoreItem(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF00EEFF), fontSize: 11, letterSpacing: 3, fontFamily: 'Courier')),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: Color(0xFFFFD700), fontSize: 16, letterSpacing: 4, fontFamily: 'Courier', fontWeight: FontWeight.bold)),
      ],
    );
  }
}

class _CyberpunkButton extends StatefulWidget {
  final String label;
  final String icon;
  final VoidCallback onTap;
  final AnimationController glowController;
  final Color color;

  const _CyberpunkButton({
    required this.label,
    required this.icon,
    required this.onTap,
    required this.glowController,
    required this.color,
  });

  @override
  State<_CyberpunkButton> createState() => _CyberpunkButtonState();
}

class _CyberpunkButtonState extends State<_CyberpunkButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: widget.glowController,
          builder: (context, _) {
            final g = 0.4 + 0.6 * widget.glowController.value;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(
                  color: widget.color.withOpacity(_hovered ? 1.0 : 0.7),
                  width: _hovered ? 2 : 1.5,
                ),
                color: widget.color.withOpacity(_hovered ? 0.15 : 0.05),
                boxShadow: [
                  BoxShadow(
                    color: widget.color.withOpacity((_hovered ? 0.4 : 0.15) * g),
                    blurRadius: _hovered ? 24 : 12,
                    spreadRadius: _hovered ? 2 : 0,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.icon, style: TextStyle(fontSize: 16, color: widget.color)),
                  const SizedBox(width: 10),
                  Text(
                    widget.label,
                    style: TextStyle(
                      color: widget.color,
                      fontSize: 16,
                      fontFamily: 'Courier',
                      fontWeight: FontWeight.bold,
                      letterSpacing: 3,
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

class _CornerWidget extends StatelessWidget {
  final bool flipX;
  final bool flipY;
  const _CornerWidget({required this.flipX, required this.flipY});

  @override
  Widget build(BuildContext context) {
    return Transform.flip(
      flipX: flipX,
      flipY: flipY,
      child: SizedBox(width: 56, height: 56, child: CustomPaint(painter: _CornerPainter())),
    );
  }
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = const Color(0xFF00EEFF).withOpacity(0.8)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(Offset.zero, const Offset(36, 0), linePaint);
    canvas.drawLine(Offset.zero, const Offset(0, 36), linePaint);
    final dimPaint = Paint()
      ..color = const Color(0xFF00EEFF).withOpacity(0.3)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(8, 8), const Offset(24, 8), dimPaint);
    canvas.drawLine(const Offset(8, 8), const Offset(8, 24), dimPaint);
    final dotPaint = Paint()..color = const Color(0xFFFFD700)..style = PaintingStyle.fill;
    canvas.drawCircle(Offset.zero, 4, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

class _PacmanIconPainter extends CustomPainter {
  final double mouthOpen;
  _PacmanIconPainter(this.mouthOpen);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFFFD700)..style = PaintingStyle.fill;
    final mouthAngle = mouthOpen * 35 * (pi / 180);
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: size.width / 2),
      mouthAngle,
      (2 * pi) - (2 * mouthAngle),
      true,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _PacmanIconPainter old) => old.mouthOpen != mouthOpen;
}

class _ScanlinePainter extends CustomPainter {
  final double progress;
  _ScanlinePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final staticPaint = Paint()..color = const Color(0xFF00EEFF).withOpacity(0.018)..strokeWidth = 1;
    for (double y = 0; y < size.height; y += 4) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), staticPaint);
    }
    final scanY = (progress * (size.height + 80)) - 40;
    if (scanY >= 0 && scanY <= size.height) {
      final glowPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            const Color(0xFF00EEFF).withOpacity(0.06),
            const Color(0xFF00EEFF).withOpacity(0.12),
            const Color(0xFF00EEFF).withOpacity(0.06),
            Colors.transparent,
          ],
          stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ).createShader(Rect.fromLTWH(0, scanY - 6, size.width, 12))
        ..strokeWidth = 12
        ..style = PaintingStyle.stroke;
      canvas.drawLine(Offset(0, scanY), Offset(size.width, scanY), glowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScanlinePainter old) => old.progress != progress;
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF00EEFF).withOpacity(0.035)..strokeWidth = 0.8;
    const step = 44.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}
