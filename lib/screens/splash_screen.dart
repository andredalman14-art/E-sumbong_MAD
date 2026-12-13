import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.initialize,
    required this.child,
  });

  final Future<void> Function() initialize;
  final Widget child;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      _animation.forward();
      try {
        await Future.wait([
          widget.initialize(),
          Future<void>.delayed(const Duration(seconds: 2)),
        ]);
        if (!mounted) return;
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
        setState(() => _ready = true);
      } catch (error, stack) {
        FlutterError.reportError(FlutterErrorDetails(
          exception: error,
          stack: stack,
          context: ErrorDescription('while starting E-Sumbong'),
        ));
        if (mounted) setState(() => _failed = true);
      }
    });
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        layoutBuilder: (current, previous) => Stack(
          fit: StackFit.expand,
          children: [...previous, if (current != null) current],
        ),
        child: _ready ? widget.child : _artwork(),
      ),
    );
  }

  Widget _artwork() {
    final logo = _animation.drive(CurveTween(
      curve: const Interval(0, 0.72, curve: Curves.easeOutCubic),
    ));
    final details = _animation.drive(CurveTween(
      curve: const Interval(0.48, 1, curve: Curves.easeOut),
    ));
    return Material(
      color: const Color(0xFFFAF7FF),
      child: LayoutBuilder(builder: (context, bounds) {
        final width = bounds.maxWidth;
        final height = bounds.maxHeight;
        final logoWidth = math.min(width * 0.76, height * 0.54);
        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              radius: 1,
              colors: [Colors.white, Color(0xFFFAF7FF), Color(0xFFEDE0FF)],
            ),
          ),
          child: Stack(fit: StackFit.expand, children: [
            CustomPaint(painter: _CornerWaves()),
            Align(
              alignment: Alignment.bottomCenter,
              child: ExcludeSemantics(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.white],
                    stops: [0, 0.14],
                  ).createShader(rect),
                  child: Image.asset('assets/images/splash_hall.png',
                      width: width,
                      height: math.min(height * 0.36, width * 0.62),
                      fit: BoxFit.fill),
                ),
              ),
            ),
            SafeArea(
                child: Center(
                    child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FadeTransition(
                    opacity: logo,
                    child: ScaleTransition(
                      scale: Tween(begin: 0.9, end: 1.0).animate(logo),
                      child: Image.asset('assets/images/e_sumbong_logo.png',
                          width: logoWidth, semanticLabel: 'E-Sumbong'),
                    )),
                SizedBox(height: math.min(18, height * 0.02)),
                FadeTransition(
                    opacity: details,
                    child: Column(children: [
                      const Text('Barangay Complaint\nManagement System',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 18,
                              height: 1.1,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF4A00B8))),
                      const SizedBox(height: 14),
                      if (_failed)
                        const Text(
                            'Unable to start E-Sumbong. Please reopen the app.',
                            textAlign: TextAlign.center)
                      else
                        const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF6200EE),
                                semanticsLabel: 'Loading')),
                    ])),
              ],
            ))),
          ]),
        );
      }),
    );
  }
}

class _CornerWaves extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final width = math.min(size.width, size.height);
    final depth = math.min(size.height * 0.21, width * 0.4);
    canvas.scale(width, depth);
    void wave(double span, double drop, Color color) {
      final path = Path()
        ..lineTo(span, 0)
        ..cubicTo(span * 0.48, drop * 0.25, span * 0.46, drop * 0.76, 0, drop)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }

    wave(0.7, 1, const Color(0xFFCAABFC));
    wave(0.51, 0.79, const Color(0xFFA855F7));
    wave(0.27, 0.59, const Color(0xFF7024CD));
  }

  @override
  bool shouldRepaint(_CornerWaves oldDelegate) => false;
}
