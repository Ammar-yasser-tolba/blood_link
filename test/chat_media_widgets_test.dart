import 'dart:convert';
import 'dart:typed_data';

import 'package:blood_link/core/theme/bl_theme.dart';
import 'package:blood_link/core/utils/audio_pipeline.dart';
import 'package:blood_link/features/chat/presentation/widgets/chat_message_bubble.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// Smoke checks for the voice bubble and the image viewer download
/// button — runtime widget coverage that needs no Firebase or device.
void main() {
  final img.Image pngImage = img.Image(200, 120);
  img.fill(pngImage, 0xFFC81E1E);
  final Uint8List png =
      Uint8List.fromList(img.encodePng(pngImage));
  final String voiceB64 = AudioPipeline.toBase64(
    Uint8List.fromList(utf8.encode('fake-m4a-bytes')),
  );

  Widget wrap(Widget child) => MaterialApp(
        theme: BlTheme.light(),
        home: Scaffold(body: Center(child: child)),
      );

  testWidgets('voice bubble renders play control and duration',
      (WidgetTester tester) async {
    await tester.pumpWidget(wrap(
      ChatVoiceBubble(
        id: 'v1',
        audioBase64: voiceB64,
        // Decode now runs off-isolate (async); supplying bytes keeps this
        // render smoke test synchronous — the decode path itself is
        // covered by the isolate helpers, not this widget test.
        audioBytes: Uint8List.fromList(utf8.encode('fake-m4a-bytes')),
        durationMs: 12500,
        outgoing: true,
      ),
    ));
    await tester.pump();
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    expect(find.text('0:13'), findsOneWidget);
  });

  testWidgets('fullscreen image viewer shows download action',
      (WidgetTester tester) async {
    await tester.pumpWidget(wrap(
      SizedBox(
        width: 300,
        height: 200,
        child: ChatImageBubble(imageBytes: png),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(InkWell).first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.download), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
  });
}
