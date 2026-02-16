import 'package:esme2526/utils/pdf_to_image.dart';
import 'package:esme2526/utils/qr_decode_from_bytes.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Écran de scan QR code. Retourne le contenu du QR via [Navigator.pop] avec la valeur scannée.
class QrScannerPage extends StatefulWidget {
  const QrScannerPage({
    super.key,
    this.title = 'Scanner un QR code',
    this.hint = 'Visez le QR code de votre carte ou badge',
  });

  final String title;
  final String hint;

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  bool _hasScanned = false;
  bool _isAnalyzingFile = false;

  void _onDetect(BarcodeCapture capture) {
    if (_hasScanned) return;
    final List<Barcode> barcodes = capture.barcodes;
    for (final barcode in barcodes) {
      final String? raw = barcode.rawValue;
      if (raw != null && raw.trim().isNotEmpty) {
        _hasScanned = true;
        Navigator.of(context).pop(raw.trim());
        return;
      }
    }
  }

  /// Ouvre le sélecteur de fichier (PDF ou image) et décode le QR code contenu.
  Future<void> _pickFileAndDecodeQr() async {
    // FileType.any pour que le sélecteur accepte PDF et images sur toutes les plateformes (iOS inclus).
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true, // Nécessaire sur le web (pas de chemin fichier)
    );
    if (!mounted || result == null || result.files.isEmpty) return;
    final file = result.files.single;
    String? imagePath = file.path;
    final bytes = file.bytes;

    final ext = (file.name.contains('.') ? file.name.split('.').last : '').toLowerCase();
    const allowed = ['pdf', 'png', 'jpg', 'jpeg'];
    if (ext.isEmpty || !allowed.contains(ext)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Format non supporté. Choisissez un fichier PDF ou une image (PNG, JPG).'),
          ),
        );
      }
      return;
    }

    // Sur le web, path est souvent null : on décode à partir des octets.
    if (imagePath == null || imagePath.isEmpty) {
      if (bytes == null || bytes.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Impossible de lire le fichier. Réessayez ou utilisez une image.'),
            ),
          );
        }
      return;
    }
    final isPdfByBytes = bytes.length >= 5 &&
          bytes[0] == 0x25 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x44 &&
          bytes[3] == 0x46; // %PDF
      if (ext == 'pdf' || isPdfByBytes) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'L\'import PDF n\'est pas disponible sur le navigateur. Utilisez une image PNG ou JPG du QR code.',
              ),
              duration: Duration(seconds: 5),
            ),
          );
        }
        return;
      }
      if (ext != 'png' && ext != 'jpg' && ext != 'jpeg') {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Format non supporté. Utilisez PNG ou JPG.')),
          );
        }
        return;
      }
      setState(() => _isAnalyzingFile = true);
      try {
        final qrText = decodeQrFromImageBytes(bytes);
        if (!mounted) return;
        if (qrText != null && qrText.trim().isNotEmpty) {
          _hasScanned = true;
          Navigator.of(context).pop(qrText.trim());
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aucun QR code trouvé dans l\'image.')),
        );
      } finally {
        if (mounted) setState(() => _isAnalyzingFile = false);
      }
      return;
    }

    // Mobile / desktop : chemin disponible, utiliser le scanner natif.
    setState(() => _isAnalyzingFile = true);
    try {
      if (imagePath.toLowerCase().endsWith('.pdf')) {
        try {
          // Sur iOS, le chemin peut être inaccessible : copier dans le sandbox ou utiliser les octets.
          String? pathToRender = await copyFileToAppTemp(imagePath) ?? imagePath;
          imagePath = await renderPdfFirstPageToTempImage(pathToRender);
          // Si le rendu échoue et qu'on a les octets (withData: true), écrire le PDF en temp et réessayer.
          if ((imagePath == null || imagePath.isEmpty) && bytes != null && bytes.isNotEmpty) {
            final pdfTempPath = await writePdfBytesToTemp(bytes);
            if (pdfTempPath != null) {
              imagePath = await renderPdfFirstPageToTempImage(pdfTempPath);
            }
          }
          if (!mounted) return;
          if (imagePath == null || imagePath.isEmpty) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Impossible de lire le PDF. Utilisez une image PNG ou JPG du QR, ou réessayez avec un autre fichier.',
                  ),
                  duration: Duration(seconds: 5),
                ),
              );
            }
            return;
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Erreur lors de la lecture du PDF: $e'),
                duration: const Duration(seconds: 4),
              ),
            );
          }
          return;
        }
      } else {
        final tempPath = await copyFileToAppTemp(imagePath);
        if (tempPath != null && tempPath.isNotEmpty) imagePath = tempPath;
      }
      final capture = await _controller.analyzeImage(imagePath);
      if (!mounted) return;
      if (capture == null || capture.barcodes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Aucun QR code trouvé dans le fichier.'),
          ),
        );
        return;
      }
      for (final barcode in capture.barcodes) {
        final raw = barcode.rawValue;
        if (raw != null && raw.trim().isNotEmpty) {
          _hasScanned = true;
          Navigator.of(context).pop(raw.trim());
          return;
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucun QR code valide trouvé.')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lecture: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isAnalyzingFile = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file),
            tooltip: 'Importer un PDF ou une image',
            onPressed: _pickFileAndDecodeQr,
          ),
          IconButton(
            icon: ValueListenableBuilder(
              valueListenable: _controller,
              builder: (context, state, child) {
                switch (state.torchState) {
                  case TorchState.off:
                    return const Icon(Icons.flash_off);
                  case TorchState.on:
                    return const Icon(Icons.flash_on);
                  default:
                    return const Icon(Icons.flash_off);
                }
              },
            ),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 2),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 48,
            child: Text(
              widget.hint,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                shadows: [
                  Shadow(color: Colors.black54, offset: Offset(1, 1), blurRadius: 4),
                ],
              ),
            ),
          ),
          if (_isAnalyzingFile)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Analyse du fichier...',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
