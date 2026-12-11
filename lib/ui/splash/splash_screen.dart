import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Cores da marca usadas na abertura (iguais ao ecrã nativo de arranque).
const kSplashBackground = Color(0xFF0B2E29);
const _gold = Color(0xFFF5B701);
const _ink = Color(0xFFEEF6F3);
const _soft = Color(0xFFBFD8D2);

/// Tamanho do ícone no ecrã nativo (iOS: 120 pt, Android: 120 dp). A abertura
/// em Flutter começa exatamente igual, para a passagem ser imperceptível.
const double _markSize = 120;

/// Mostra a abertura animada e, no fim, passa para [child] com um fade.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child, this.enabled = true});

  final Widget child;

  /// Desligado nos testes, para irem direto à app.
  final bool enabled;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  late bool _showSplash = widget.enabled;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 450),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: _showSplash
          ? SplashScreen(key: const ValueKey('splash'), onDone: () => setState(() => _showSplash = false))
          : KeyedSubtree(key: const ValueKey('app'), child: widget.child),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    });

  late final _lift = CurvedAnimation(parent: _c, curve: const Interval(0.0, 0.32, curve: Curves.easeInOutCubic));
  late final _word = CurvedAnimation(parent: _c, curve: const Interval(0.18, 0.5, curve: Curves.easeOutCubic));
  late final _tag = CurvedAnimation(parent: _c, curve: const Interval(0.36, 0.64, curve: Curves.easeOut));
  late final _shine = CurvedAnimation(parent: _c, curve: const Interval(0.08, 0.42, curve: Curves.easeInOut));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_c.isAnimating && !_c.isCompleted) {
      // Com "reduzir movimento" ligado, mostra o logotipo completo sem deslocações.
      if (MediaQuery.disableAnimationsOf(context)) _c.value = 0.64;
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: kSplashBackground,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            return Stack(
              alignment: Alignment.center,
              children: [
                // Brilho suave atrás do ícone
                Opacity(
                  opacity: 0.55 * _lift.value,
                  child: Transform.translate(
                    offset: Offset(0, -64 * _lift.value),
                    child: Container(
                      width: 360,
                      height: 360,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [Color(0x5500B08A), Color(0x0000B08A)]),
                      ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(0, -64 * _lift.value),
                  child: SizedBox.square(
                    dimension: _markSize,
                    child: CustomPaint(painter: KumbuMarkPainter(shine: _shine.value)),
                  ),
                ),
                Transform.translate(
                  offset: Offset(0, 46 + 18 * (1 - _word.value)),
                  child: Opacity(
                    opacity: _word.value,
                    child: Semantics(
                      label: 'Kumbu',
                      child: const SizedBox(width: 176, height: 176 * 188 / 670, child: CustomPaint(painter: KumbuWordmarkPainter())),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(0, 104 + 10 * (1 - _tag.value)),
                  child: Opacity(
                    opacity: _tag.value,
                    child: const Text(
                      'Gestão das suas finanças',
                      style: TextStyle(color: _soft, fontSize: 15, letterSpacing: 0.4, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Ícone Kumbu (o "K" com a seta dourada) — mesma geometria de assets/brand/kumbu-icone.svg.
class KumbuMarkPainter extends CustomPainter {
  const KumbuMarkPainter({this.shine = 0});

  /// 0→1: um reflexo de luz atravessa o ícone na diagonal.
  final double shine;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 1024;
    canvas.save();
    canvas.scale(s);
    const rect = Rect.fromLTWH(0, 0, 1024, 1024);
    final tile = RRect.fromRectAndRadius(rect, const Radius.circular(230));
    canvas.drawRRect(
      tile,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-1, -1),
          end: Alignment(-0.3, 1),
          colors: [Color(0xFF00B08A), Color(0xFF004D40)],
        ).createShader(rect),
    );

    Paint stroke(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = 104
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(360, 300), const Offset(360, 724), stroke(Colors.white));
    canvas.drawLine(const Offset(450, 585), const Offset(670, 724), stroke(Colors.white));
    canvas.drawLine(const Offset(372, 600), const Offset(632, 362), stroke(_gold));
    canvas.drawPath(
      Path()
        ..moveTo(701, 299)
        ..lineTo(662, 508)
        ..lineTo(489, 319)
        ..close(),
      Paint()..color = _gold,
    );

    if (shine > 0 && shine < 1) {
      canvas.clipRRect(tile);
      final x = -600 + 2200 * shine;
      canvas.drawRect(
        rect,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: const [Color(0x00FFFFFF), Color(0x33FFFFFF), Color(0x00FFFFFF)],
            stops: const [0.0, 0.5, 1.0],
          ).createShader(Rect.fromLTWH(x - 260, x - 260, 520, 520)),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(KumbuMarkPainter old) => old.shine != shine;
}

/// Palavra "kumbu" em traço arredondado — mesma geometria de assets/brand/kumbu-wordmark.svg
/// (viewBox -4 26 670 188).
class KumbuWordmarkPainter extends CustomPainter {
  const KumbuWordmarkPainter({this.ink = _ink, this.accent = _gold});

  final Color ink;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 670;
    canvas.save();
    canvas.scale(s);
    canvas.translate(4, -26);
    final p = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 28
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    void u(double x) {
      canvas.drawPath(
        Path()
          ..moveTo(x, 100)
          ..lineTo(x, 164)
          ..arcToPoint(Offset(x + 72, 164), radius: const Radius.circular(36), clockwise: false)
          ..lineTo(x + 72, 100)
          ..moveTo(x + 72, 100)
          ..lineTo(x + 72, 200),
        p,
      );
    }

    // k
    canvas.drawLine(const Offset(14, 40), const Offset(14, 200), p);
    canvas.drawLine(const Offset(50, 146), const Offset(86, 200), p);
    // u
    u(132);
    // m
    canvas.drawPath(
      Path()
        ..moveTo(256, 100)
        ..lineTo(256, 200)
        ..moveTo(256, 136)
        ..arcToPoint(const Offset(320, 136), radius: const Radius.circular(32))
        ..lineTo(320, 200)
        ..moveTo(320, 136)
        ..arcToPoint(const Offset(384, 136), radius: const Radius.circular(32))
        ..lineTo(384, 200),
      p,
    );
    // b
    canvas.drawLine(const Offset(436, 40), const Offset(436, 200), p);
    canvas.drawCircle(const Offset(476, 160), 40, p);
    // u
    u(568);
    // braço dourado do k
    canvas.drawLine(const Offset(24, 170), const Offset(84, 112), p..color = accent);
    canvas.restore();
  }

  @override
  bool shouldRepaint(KumbuWordmarkPainter old) => old.ink != ink || old.accent != accent;
}
