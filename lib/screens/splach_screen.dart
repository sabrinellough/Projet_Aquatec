import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo AQUATEQ
            Container(
              width: 200,
              height: 200,
              child: Image.asset('assets/images/logo.png', fit: BoxFit.contain),
            ),
            const SizedBox(height: 20),
            const Text(
              'AQUATEC',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
                fontFamily: 'Arial',
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Turbidity & quality water',
              style: TextStyle(fontSize: 18, color: AppTheme.primaryColor),
            ),
            const SizedBox(height: 60),
            ElevatedButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              },
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Get started', style: TextStyle(fontSize: 18)),
                  SizedBox(width: 8),
                  Icon(Icons.water_drop, size: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AquateqLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.35;

    // Circuit lines (left side)
    paint.strokeWidth = 2.5;
    for (int i = 0; i < 3; i++) {
      double y = center.dy - 40 + i * 40;
      canvas.drawLine(Offset(20, y), Offset(center.dx - radius - 10, y), paint);
      // Small squares at ends
      canvas.drawRect(
        Rect.fromCenter(center: Offset(20, y), width: 12, height: 12),
        paint..style = PaintingStyle.fill,
      );
      paint.style = PaintingStyle.stroke;
    }

    // Main circle
    canvas.drawCircle(center, radius, paint);

    // Letter A inside circle
    final textPainter = TextPainter(
      text: const TextSpan(
        text: 'A',
        style: TextStyle(
          fontSize: 60,
          fontWeight: FontWeight.bold,
          color: AppTheme.primaryColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(center.dx - 25, center.dy - 35));

    // Horizontal lines (right side)
    paint.strokeWidth = 2.5;
    for (int i = 0; i < 4; i++) {
      double y = center.dy - 30 + i * 20;
      canvas.drawLine(
        Offset(center.dx + radius + 10, y),
        Offset(size.width - 20, y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
