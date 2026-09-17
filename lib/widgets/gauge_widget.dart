import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class GaugeWidget extends StatefulWidget {
  final double value;
  final double maxValue;
  final String unit;

  /// À partir de cette valeur (incluse), la gauge est en zone SÛRE (bleu).
  final double safeMin;

  /// En dessous de cette valeur : zone CRITIQUE (rouge + icône clignotante).
  /// Entre [warningMin] et [safeMin] : zone d'ALERTE (rouge clair).
  final double warningMin;

  const GaugeWidget({
    super.key,
    required this.value,
    required this.maxValue,
    required this.unit,
    this.safeMin = 2000,
    this.warningMin = 1250,
  });

  @override
  State<GaugeWidget> createState() => _GaugeWidgetState();
}

class _GaugeWidgetState extends State<GaugeWidget>
    with TickerProviderStateMixin {
  // Anime la valeur affichée quand une nouvelle mesure arrive
  late final AnimationController _valueController;
  late Animation<double> _valueAnimation;
  late Animation<Color?> _colorAnimation;

  // Fait clignoter l'icône de danger en continu
  late final AnimationController _blinkController;

  double _previousValue = 0;

  static const Color _safeColor = Color.fromARGB(255, 1, 134, 196); // bleu
  static const Color _criticalColor = Color.fromARGB(255, 203, 49, 49); // rouge
  static final Color _warningColor = Colors.red.shade200; // rouge clair

  @override
  void initState() {
    super.initState();

    _previousValue = widget.value;

    _valueController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _valueAnimation = Tween<double>(begin: widget.value, end: widget.value)
        .animate(
          CurvedAnimation(parent: _valueController, curve: Curves.easeOutCubic),
        );
    _colorAnimation = ColorTween(
      begin: _colorForValue(widget.value),
      end: _colorForValue(widget.value),
    ).animate(_valueController);

    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant GaugeWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Nouvelle valeur mesurée reçue : on anime en douceur vers cette valeur
    if (oldWidget.value != widget.value) {
      final fromColor = _colorAnimation.value ?? _colorForValue(_previousValue);
      final toColor = _colorForValue(widget.value);

      _valueAnimation =
          Tween<double>(
            begin: _valueAnimation.value,
            end: widget.value,
          ).animate(
            CurvedAnimation(
              parent: _valueController,
              curve: Curves.easeOutCubic,
            ),
          );
      _colorAnimation = ColorTween(begin: fromColor, end: toColor).animate(
        CurvedAnimation(parent: _valueController, curve: Curves.easeOutCubic),
      );

      _previousValue = widget.value;
      _valueController
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _valueController.dispose();
    _blinkController.dispose();
    super.dispose();
  }

  Color _colorForValue(double value) {
    if (value < widget.warningMin) return _criticalColor;
    if (value < widget.safeMin) return _warningColor;
    return _safeColor;
  }

  bool _isCriticalFor(double value) => value < widget.warningMin;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _valueController,
      builder: (context, child) {
        final animatedValue = _valueAnimation.value;
        final animatedColor = _colorAnimation.value ?? _safeColor;
        final isCritical = _isCriticalFor(animatedValue);

        return SizedBox(
          height: 220,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              // Halo doux derrière la gauge, teinté selon la zone actuelle
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          animatedColor.withOpacity(0.10),
                          Colors.transparent,
                        ],
                        radius: 0.85,
                      ),
                    ),
                  ),
                ),
              ),
              CustomPaint(
                size: const Size(double.infinity, 200),
                painter: GaugePainter(
                  value: animatedValue,
                  maxValue: widget.maxValue,
                  gaugeColor: animatedColor,
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Valeur de Turbidité:',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.textColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${animatedValue.toInt()} ${widget.unit}',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: animatedColor,
                          shadows: [
                            Shadow(
                              color: animatedColor.withOpacity(0.25),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Icône de danger clignotante, uniquement en zone critique
              if (isCritical)
                Positioned(
                  top: 4,
                  child: AnimatedBuilder(
                    animation: _blinkController,
                    builder: (context, iconChild) {
                      return Opacity(
                        opacity: 0.3 + 0.7 * _blinkController.value,
                        child: Transform.scale(
                          scale: 0.95 + 0.1 * _blinkController.value,
                          child: iconChild,
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: _criticalColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _criticalColor.withOpacity(0.5),
                            blurRadius: 10,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.warning_rounded,
                        color: Colors.white,
                        size: 29,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class GaugePainter extends CustomPainter {
  final double value;
  final double maxValue;
  final Color gaugeColor; // Couleur dynamique (déjà interpolée) selon la zone

  GaugePainter({
    required this.value,
    required this.maxValue,
    required this.gaugeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.85);
    final radius = size.width * 0.42;
    const strokeWidth = 20.0;

    // 1. Arc de fond (piste grise/accentuée, inchangée)
    final bgPaint = Paint()
      ..color = AppTheme.accentColor.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      3.14159,
      3.14159,
      false,
      bgPaint,
    );

    // 2. Petites graduations le long de l'arc, pour un rendu plus "instrument"
    final tickPaint = Paint()
      ..color = Colors.grey.withOpacity(0.35)
      ..strokeWidth = 2;
    const tickCount = 10;
    for (int i = 0; i <= tickCount; i++) {
      final angle = 3.14159 + (3.14159 * i / tickCount);
      final outer = Offset(
        center.dx + (radius + strokeWidth / 2 + 4) * _cos(angle),
        center.dy + (radius + strokeWidth / 2 + 4) * _sin(angle),
      );
      final inner = Offset(
        center.dx + (radius + strokeWidth / 2) * _cos(angle),
        center.dy + (radius + strokeWidth / 2) * _sin(angle),
      );
      canvas.drawLine(inner, outer, tickPaint);
    }

    // 3. Arc de progression avec dégradé subtil pour un rendu plus "vivant"
    final progress = (value / maxValue).clamp(0.0, 1.0);
    final sweepAngle = 3.14159 * progress;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final valuePaint = Paint()
      ..shader = SweepGradient(
        startAngle: 3.14159,
        endAngle: 3.14159 * 2,
        colors: [gaugeColor.withOpacity(0.55), gaugeColor],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, 3.14159, sweepAngle, false, valuePaint);

    // 4. Point lumineux à l'extrémité de l'arc (effet "curseur" de jauge)
    if (progress > 0) {
      final endAngle = 3.14159 + sweepAngle;
      final tip = Offset(
        center.dx + radius * _cos(endAngle),
        center.dy + radius * _sin(endAngle),
      );
      canvas.drawCircle(
        tip,
        strokeWidth / 2 + 3,
        Paint()..color = gaugeColor.withOpacity(0.25),
      );
      canvas.drawCircle(
        tip,
        strokeWidth / 2 - 2,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(tip, strokeWidth / 2 - 5, Paint()..color = gaugeColor);
    }
  }

  double _cos(double angle) => math.cos(angle);
  double _sin(double angle) => math.sin(angle);

  @override
  bool shouldRepaint(covariant GaugePainter oldDelegate) {
    return oldDelegate.value != value ||
        oldDelegate.maxValue != maxValue ||
        oldDelegate.gaugeColor != gaugeColor;
  }
}
