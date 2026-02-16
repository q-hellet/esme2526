import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:esme2526/screens/user_page.dart';
import 'package:esme2526/services/qr_pdf_export_service.dart';
import 'package:share_plus/share_plus.dart';

/// Affiche le QR code de l'utilisateur (connexion + validation des paris).
/// Utilisé après inscription ou depuis le profil.
class ShowMyQrPage extends StatefulWidget {
  const ShowMyQrPage({
    super.key,
    required this.cardId,
    this.isAfterRegistration = false,
  });

  final String cardId;
  final bool isAfterRegistration;

  @override
  State<ShowMyQrPage> createState() => _ShowMyQrPageState();
}

class _ShowMyQrPageState extends State<ShowMyQrPage> {
  bool _isExporting = false;

  Future<void> _exportQrAsPdf([BuildContext? buttonContext]) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final bytes = await QrPdfExportService.generatePdfBytes(widget.cardId);
      const fileName = 'mon-qr-esme2526.pdf';

      // Sur iOS/iPad, sharePositionOrigin doit être un Rect non nul pour le popover.
      Rect? shareOrigin;
      final ctx = buttonContext ?? context;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box != null && box.hasSize) {
        shareOrigin = Rect.fromLTWH(
          box.localToGlobal(Offset.zero).dx,
          box.localToGlobal(Offset.zero).dy,
          box.size.width,
          box.size.height,
        );
      }
      await Share.shareXFiles(
        [
          XFile.fromData(
            bytes,
            name: fileName,
            mimeType: 'application/pdf',
          ),
        ],
        text: 'Mon QR de connexion - ESME2526',
        sharePositionOrigin: shareOrigin ?? Rect.fromLTWH(0, 0, 1, 1),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'PDF prêt. Enregistrez-le ou partagez-le pour le conserver en lieu sûr.',
            ),
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de l\'export : $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon QR code'),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              const Text(
                'Votre QR de connexion',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.isAfterRegistration
                    ? 'Enregistrez ce QR en PDF ou par capture d\'écran pour vous connecter et valider vos paris.'
                    : 'Scannez ce QR pour vous connecter sur un autre appareil ou pour valider un pari.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 32),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: QrImageView(
                    data: widget.cardId,
                    version: QrVersions.auto,
                    size: 220,
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Card(
                color: Colors.amber.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.amber.shade800),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Gardez ce QR en lieu sûr. Il sert à vous connecter et à confirmer vos paris.',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.amber.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Builder(
                builder: (ctx) => FilledButton.icon(
                  onPressed: _isExporting ? null : () => _exportQrAsPdf(ctx),
                icon: _isExporting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.picture_as_pdf),
                label: Text(
                  _isExporting ? 'Génération...' : 'Enregistrer le QR en PDF',
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  backgroundColor: const Color(0xFF1A237E),
                  foregroundColor: Colors.white,
                ),
              ),
              ),
              const SizedBox(height: 16),
              if (widget.isAfterRegistration)
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (context) => const UserPage()),
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.check),
                  label: const Text('J\'ai enregistré mon QR - Continuer'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    backgroundColor: const Color(0xFF1A237E),
                    foregroundColor: Colors.white,
                  ),
                )
              else
                TextButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Retour'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
