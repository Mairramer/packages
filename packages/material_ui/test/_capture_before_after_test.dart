// Temporary test to capture real before/after PNGs for flutter/flutter#5613.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const String _artifactDir =
    '/Users/mairramersilva/.gemini/antigravity/brain/08774b79-22e1-48ce-a9eb-e6779db7e05f';

Future<void> _saveBoundaryPng(WidgetTester tester, GlobalKey key, String filename) async {
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final ui.Image image = (await tester.runAsync(() => boundary.toImage(pixelRatio: 2.0)))!;
  final ByteData byteData = (await tester.runAsync<ByteData?>(
    () => image.toByteData(format: ui.ImageByteFormat.png),
  ))!;
  await tester.runAsync(() async {
    final file = File('$_artifactDir/$filename');
    await file.writeAsBytes(byteData.buffer.asUint8List());
  });
}

Widget _buildScene({required GlobalKey key, required Widget appBar, required String label}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: false),
    home: Center(
      child: RepaintBoundary(
        key: key,
        child: ColoredBox(
          color: const Color(0xFFF5F5F5),
          child: SizedBox(
            width: 360,
            height: 150,
            child: Stack(
              children: <Widget>[
                // Previous route (underneath, visible during iOS back swipe).
                const Positioned.fill(
                  child: ColoredBox(color: Colors.white),
                ),
                // Swiping route shifted 80px to the right to expose the AppBar's left corner.
                Positioned(
                  left: 80,
                  top: 0,
                  right: 0,
                  bottom: 0,
                  child: Stack(
                    children: <Widget>[
                      const Positioned.fill(
                        child: ColoredBox(color: Colors.white),
                      ),
                      Positioned(
                        left: 0,
                        top: 0,
                        right: 0,
                        height: kToolbarHeight,
                        child: appBar,
                      ),
                      // Subtle vertical border representing the page edge during back swipe.
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        child: Container(
                          width: 1,
                          color: const Color(0x22000000),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 10,
                  bottom: 10,
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: Color(0xFF424242),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('Capture before and after AppBar shadow PNGs', (WidgetTester tester) async {
    debugDisableShadows = false;
    try {
      // Before: default Material/PhysicalModel shadow on exact [0, width] rect.
      final GlobalKey beforeKey = GlobalKey();
      await tester.pumpWidget(
        _buildScene(
          key: beforeKey,
          label: 'ANTES (PhysicalModel)',
          appBar: const Material(
            color: Colors.blue,
            elevation: 8.0,
            shadowColor: Colors.black,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.only(left: 16),
                child: Text(
                  'Second Screen',
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _saveBoundaryPng(tester, beforeKey, 'before_appbar_shadow.png');

      // After: fixed AppBar with extended horizontally-clipped shadow.
      final GlobalKey afterKey = GlobalKey();
      await tester.pumpWidget(
        _buildScene(
          key: afterKey,
          label: 'DEPOIS (Fix #5613)',
          appBar: AppBar(
            title: const Text('Second Screen'),
            backgroundColor: Colors.blue,
            elevation: 8.0,
            shadowColor: Colors.black,
            automaticallyImplyLeading: false,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _saveBoundaryPng(tester, afterKey, 'after_appbar_shadow.png');
    } finally {
      debugDisableShadows = true;
    }
  });
}

