import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// Shared image pipeline (fix round 2): pick → downscale → JPEG → base64.
///
/// Firebase Storage is not provisioned on the Spark plan, so images are
/// stored inside Firestore documents instead (1 MiB doc limit). This
/// pipeline guarantees the encoded payload stays small enough:
/// max 1024 px on the long side and under [maxBytes] after JPEG
/// compression (target 250 KB, hard fail above 280 KB).
class ImagePipeline {
  ImagePipeline._();

  static const int maxDimension = 1024;
  static const int targetBytes = 250 * 1024;
  static const int hardLimitBytes = 280 * 1024;

  /// Picks an image and returns its compressed JPEG bytes, or null when
  /// the user cancels. Throws [ImageTooLargeException] when even the
  /// hardest allowed compression exceeds [hardLimitBytes].
  static Future<Uint8List?> pickCompressed({
    ImageSource source = ImageSource.gallery,
    int quality = 85,
  }) async {
    final XFile? picked = await ImagePicker().pickImage(
      source: source,
      imageQuality: quality,
    );
    if (picked == null) return null;
    // XFile.readAsBytes works on every platform — File(path) throws on
    // web/desktop where picked.path is a blob URL, not a filesystem path.
    final Uint8List raw = await picked.readAsBytes();
    return compress(raw);
  }

  /// Compresses already-picked [raw] bytes (any format the `image`
  /// package decodes) to JPEG under the size limits.
  static Uint8List compress(Uint8List raw) {
    img.Image? decoded = img.decodeImage(raw);
    if (decoded == null) {
      throw const FormatException('Could not decode image');
    }
    // Bake EXIF orientation into pixels before resizing.
    decoded = img.bakeOrientation(decoded);
    if (decoded.width > maxDimension || decoded.height > maxDimension) {
      decoded = img.copyResize(
        decoded,
        width: decoded.width >= decoded.height ? maxDimension : null,
        height: decoded.height > decoded.width ? maxDimension : null,
        interpolation: img.Interpolation.average,
      );
    }
    // Quality ladder: start high, step down until under target.
    for (final int q in <int>[85, 75, 65, 55, 45, 35, 25]) {
      final Uint8List out = Uint8List.fromList(
        img.encodeJpg(decoded, quality: q),
      );
      if (out.length <= targetBytes) return out;
    }
    // Second pass: a second downscale to 512 px before giving up — a
    // noisy 1024 px image at q20 can still exceed the hard limit, and
    // hard-failing lost the user's photo entirely.
    img.Image small = img.copyResize(
      decoded,
      width: decoded.width >= decoded.height ? 512 : null,
      height: decoded.height > decoded.width ? 512 : null,
      interpolation: img.Interpolation.average,
    );
    for (final int q in <int>[60, 45, 30, 20]) {
      final Uint8List out = Uint8List.fromList(
        img.encodeJpg(small, quality: q),
      );
      if (out.length <= hardLimitBytes) return out;
    }
    throw const ImageTooLargeException();
  }

  /// base64 string for Firestore storage (doc-safe size).
  static String toBase64(Uint8List bytes) =>
      'data:image/jpeg;base64,${base64Encode(bytes)}';

  /// Strips the `data:` prefix when present; returns raw base64.
  static String base64Payload(String stored) =>
      stored.startsWith('data:')
          ? stored.substring(stored.indexOf(',') + 1)
          : stored;

  static Uint8List? decodeBytes(String? stored) {
    if (stored == null || stored.isEmpty) return null;
    try {
      // Cap decode work: anything beyond ~1.5 MB of base64 is rejected.
      final String payload = base64Payload(stored);
      if (payload.length > 1500 * 1024) return null;
      return base64Decode(payload);
    } catch (_) {
      return null;
    }
  }
}

/// Isolate entry points for `compute()` — must be top-level (not
/// closures) so they can run on a worker isolate.
Uint8List compressForIsolate(Uint8List raw) => ImagePipeline.compress(raw);

Uint8List? decodeForIsolate(String dataUri) =>
    ImagePipeline.decodeBytes(dataUri);

/// base64 data-URI encode off the UI isolate (payloads reach ~1 MB).
/// `compute()` passes a single argument, so mime travels in a record.
String encodeForIsolate((Uint8List bytes, String mime) args) =>
    'data:${args.$2};base64,${base64Encode(args.$1)}';

class ImageTooLargeException implements Exception {
  const ImageTooLargeException();
}
