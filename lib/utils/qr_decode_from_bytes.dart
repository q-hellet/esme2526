import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

/// Décode un QR code à partir des octets d'une image (PNG, JPEG, etc.).
/// Utilisé sur le web où [mobile_scanner] n'est pas disponible pour les fichiers.
/// Retourne le texte du QR ou null si aucun QR trouvé / erreur.
String? decodeQrFromImageBytes(Uint8List bytes) {
  try {
    final image = img.decodeImage(bytes);
    if (image == null) return null;
    final converted = image.convert(numChannels: 4);
    final luminanceBytes = converted
        .getBytes(order: img.ChannelOrder.abgr)
        .buffer
        .asInt32List();
    final source = RGBLuminanceSource(
      image.width,
      image.height,
      luminanceBytes,
    );
    final bitmap = BinaryBitmap(GlobalHistogramBinarizer(source));
    final reader = QRCodeReader();
    final result = reader.decode(bitmap);
    return result.text;
  } catch (_) {
    return null;
  }
}
