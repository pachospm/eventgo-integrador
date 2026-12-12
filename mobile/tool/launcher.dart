// Regenera el icono de la aplicación con "flutter test tool/launcher.dart".
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:eventgo/core/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> drawIcon(String file, int pixels) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(pixels / 100);
  const bounds = Rect.fromLTWH(0, 0, 100, 100);
  canvas.drawRect(
    bounds,
    Paint()..shader = InkColors.gradient.createShader(bounds),
  );
  canvas.translate(50, 50);
  canvas.rotate(-math.pi / 8);
  var ticket = Path()
    ..fillType = PathFillType.evenOdd
    ..addRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(-31, -21, 31, 21),
        const Radius.circular(6),
      ),
    );
  for (final x in [-31.0, 31.0]) {
    final notch = Path()
      ..addOval(Rect.fromCircle(center: Offset(x, 0), radius: 6));
    ticket = Path.combine(PathOperation.difference, ticket, notch);
  }
  for (final y in [-13.0, -4.33, 4.33, 13.0]) {
    ticket.fillType = PathFillType.evenOdd;
    ticket.addRect(
      Rect.fromCenter(center: Offset(-6, y), width: 4.5, height: 4.5),
    );
  }
  canvas.drawPath(ticket, Paint()..color = InkColors.mint);
  final picture = recorder.endRecording();
  final image = await picture.toImage(pixels, pixels);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(file).writeAsBytesSync(png!.buffer.asUint8List());
  image.dispose();
  picture.dispose();
}

void main() {
  test('Iconos del lanzador de EventGo', () async {
    const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final config = jsonDecode(File('$ios/Contents.json').readAsStringSync());
    for (final item in config['images']) {
      final size = double.parse(item['size'].split('x').first);
      final scale = int.parse(item['scale'][0]);
      await drawIcon('$ios/${item["filename"]}', (size * scale).round());
    }
    const android = {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    };
    for (final entry in android.entries) {
      await drawIcon(
        'android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png',
        entry.value,
      );
    }
  });
}
