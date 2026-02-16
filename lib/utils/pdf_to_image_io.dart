import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:pdf_image_renderer/pdf_image_renderer.dart';

/// Normalise un chemin (enlève le préfixe file:// sur iOS).
String _normalizePath(String path) {
  final p = path.trim();
  if (p.toLowerCase().startsWith('file://')) return p.substring(7);
  return p;
}

/// Copie un fichier vers le répertoire temporaire de l'app (pour que le natif puisse le lire).
Future<String?> copyFileToAppTemp(String sourcePath) async {
  final normalized = _normalizePath(sourcePath);
  final source = File(normalized);
  if (!await source.exists()) return null;
  final dir = await getTemporaryDirectory();
  final ext = normalized.contains('.') ? normalized.split('.').last.toLowerCase() : 'png';
  final name = 'qr_import.$ext';
  final dest = File('${dir.path}/$name');
  await source.copy(dest.path);
  return dest.path;
}

/// Écrit les octets d'un PDF dans un fichier temporaire et retourne son chemin.
/// Utilisé quand le chemin du fichier choisi n'est pas lisible (ex. iOS).
Future<String?> writePdfBytesToTemp(Uint8List bytes) async {
  if (bytes.isEmpty) return null;
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/qr_import.pdf');
  await file.writeAsBytes(bytes);
  return file.path;
}

/// Rend la première page du PDF en image PNG temporaire (Android, iOS, macOS, etc.).
Future<String?> renderPdfFirstPageToTempImage(String pdfPath) async {
  final renderer = PdfImageRenderer(path: pdfPath);
  await renderer.open();
  try {
    final size = await renderer.getPageSize(pageIndex: 0);
    final bytes = await renderer.renderPage(pageIndex: 0);
    if (bytes == null || bytes.isEmpty) return null;
    int w = size.width.toInt();
    int h = size.height.toInt();
    if (w <= 0 || h <= 0) return null;

    // Le renderer peut retourner un nombre d'octets différent de w*h*4 (stride, densité).
    // On n'utilise jamais plus d'octets qu'il n'y en a pour éviter RangeError.
    final expectedPixels = w * h * 4;
    Uint8List pixelBytes;
    if (bytes.length >= expectedPixels) {
      pixelBytes = Uint8List.fromList(bytes.sublist(0, expectedPixels));
    } else if (bytes.length >= 4 && bytes.length % 4 == 0) {
      // Moins d'octets : adapter la hauteur et ne prendre que les octets disponibles.
      final pixelCount = bytes.length ~/ 4;
      h = pixelCount ~/ w;
      if (h <= 0) return null;
      final usedBytes = w * h * 4;
      pixelBytes = Uint8List.fromList(bytes.sublist(0, usedBytes));
    } else {
      return null;
    }

    final image = img.Image.fromBytes(
      width: w,
      height: h,
      bytes: pixelBytes.buffer,
      numChannels: 4,
    );
    final pngBytes = img.encodePng(image);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/qr_pdf_page.png');
    await file.writeAsBytes(pngBytes);
    return file.path;
  } finally {
    await renderer.close();
  }
}
