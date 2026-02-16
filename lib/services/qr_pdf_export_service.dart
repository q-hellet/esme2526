import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:qr/qr.dart';

/// Génère un PDF contenant le QR code de connexion (pour enregistrement / partage).
class QrPdfExportService {
  /// Génère les octets du PDF (titre + QR + avertissement).
  static Future<Uint8List> generatePdfBytes(String cardId) async {
    final qrCode = QrCode.fromData(
      data: cardId,
      errorCorrectLevel: QrErrorCorrectLevel.L,
    );
    final qrImage = QrImage(qrCode);
    final moduleCount = qrImage.moduleCount;
    const moduleSize = 4.0;

    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            mainAxisAlignment: pw.MainAxisAlignment.start,
            children: [
              pw.Text(
                'Mon QR code - ESME2526',
                style: pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Votre QR de connexion et de validation des paris',
                style: const pw.TextStyle(fontSize: 14),
              ),
              pw.SizedBox(height: 24),
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: List.generate(
                    moduleCount,
                    (row) => pw.Row(
                      mainAxisSize: pw.MainAxisSize.min,
                      children: List.generate(
                        moduleCount,
                        (col) => pw.Container(
                          width: moduleSize,
                          height: moduleSize,
                          color: qrImage.isDark(row, col)
                              ? PdfColors.black
                              : PdfColors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              pw.SizedBox(height: 24),
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.amber50,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Text(
                  'Conservez ce fichier en lieu sûr. Quiconque possède ce QR peut se connecter à votre compte et valider vos paris.',
                  style: pw.TextStyle(
                    fontSize: 11,
                    color: PdfColors.amber900,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
              ),
            ],
          );
        },
      ),
    );
    return pdf.save();
  }
}
