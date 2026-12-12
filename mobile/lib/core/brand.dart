import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

const lightStatus = SystemUiOverlayStyle.light;
const darkStatus = SystemUiOverlayStyle.dark;

class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: lightStatus,
    child: ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: InkColors.gradient),
        child: CustomPaint(
          painter: const _Waves(),
          child: SafeArea(bottom: false, child: child),
        ),
      ),
    ),
  );
}

class _Waves extends CustomPainter {
  const _Waves();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final fill = Paint()..color = Colors.white.withValues(alpha: .075);
    canvas.drawPath(
      Path()
        ..moveTo(0, h * .74)
        ..cubicTo(w * .28, h * .42, w * .64, h * 1.14, w, h * .49)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      fill,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, h * .87)
        ..cubicTo(w * .3, h * 1.13, w * .62, h * .43, w, h * .78)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close(),
      fill,
    );
    final orbit = Paint()
      ..color = Colors.white.withValues(alpha: .1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 0; i < 5; i++) {
      canvas.drawCircle(Offset(w * .99, h * .04), w * .21 + i * 13, orbit);
    }
    for (final pos in [Offset(w * .105, h * .37), Offset(w * .82, h * .63)]) {
      final star = Path()
        ..moveTo(0, -7)
        ..quadraticBezierTo(0, 0, 6, 0)
        ..quadraticBezierTo(0, 0, 0, 7)
        ..quadraticBezierTo(0, 0, -6, 0)
        ..quadraticBezierTo(0, 0, 0, -7);
      canvas.drawPath(
        star.shift(pos),
        Paint()..color = Colors.white.withValues(alpha: .5),
      );
    }
  }

  @override
  bool shouldRepaint(_Waves oldDelegate) => false;
}

class EventGoLogo extends StatelessWidget {
  const EventGoLogo({super.key, this.size = 24});
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'EventGo',
    excludeSemantics: true,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Transform.rotate(
            angle: -math.pi / 8,
            child: Icon(
              Icons.confirmation_number_rounded,
              size: size * 1.22,
              color: InkColors.mint,
            ),
          ),
          SizedBox(width: size * .25),
          Text.rich(
            TextSpan(
              text: 'Event',
              children: const [
                TextSpan(
                  text: 'Go',
                  style: TextStyle(color: InkColors.mint),
                ),
              ],
            ),
            style: titleStyle(
              size,
              color: Colors.white,
            ).copyWith(letterSpacing: -size * .055),
          ),
        ],
      ),
    ),
  );
}
