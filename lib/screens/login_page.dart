import 'package:flutter/material.dart';
import 'package:esme2526/domain/card_auth_use_case.dart';
import 'package:esme2526/screens/user_page.dart';
import 'package:esme2526/screens/register_page.dart';
import 'package:esme2526/screens/qr_scanner_page.dart';

/// Page de connexion avec authentification par QR code (carte / objet connecté).
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final CardAuthUseCase _cardAuthUseCase = CardAuthUseCase();

  bool _isReading = false;
  String _statusMessage = 'Scannez le QR code de votre carte pour vous connecter';

  Future<void> _loginWithQr() async {
    setState(() {
      _statusMessage = 'Ouvrez le scanneur et visez le QR code de votre carte';
    });
    final String? scanned = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (context) => const QrScannerPage(
          title: 'Connexion par QR code',
          hint: 'Visez le QR code de votre carte ou badge',
        ),
      ),
    );
    if (!mounted || scanned == null) return;
    setState(() {
      _isReading = true;
      _statusMessage = 'Vérification en cours...';
    });
    try {
      final user = await _cardAuthUseCase.authenticateWithCardId(scanned);
      if (mounted) {
        setState(() => _statusMessage = 'Connexion réussie!');
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const UserPage()),
        );
      }
    } catch (e) {
      if (!mounted) return;
      final errorMessage = e.toString().replaceAll('Exception: ', '');
      if (errorMessage.contains('CARTE_NON_RECONNUE') ||
          errorMessage.contains('non reconnue') ||
          errorMessage.contains('non trouvée')) {
        setState(() => _statusMessage = 'Carte non enregistrée');
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const RegisterPage()),
          );
        }
      } else {
        setState(() => _statusMessage = 'Erreur: $errorMessage');
        _showMessage('Erreur: $errorMessage');
      }
    } finally {
      if (mounted) setState(() => _isReading = false);
    }
  }

  void _navigateToRegister() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const RegisterPage()),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.qr_code_scanner,
                size: 120,
                color: Colors.teal,
              ),
              const SizedBox(height: 32),

              const Text(
                'Connexion',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Scannez le QR code de votre carte (objet connecté) pour vous connecter',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 32),

              if (_statusMessage.isNotEmpty)
                Card(
                  color: _isReading ? Colors.blue.shade50 : Colors.grey.shade100,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_isReading)
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          Icon(
                            Icons.info_outline,
                            color: Colors.grey.shade700,
                          ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            _statusMessage,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _isReading ? Colors.blue.shade900 : Colors.grey.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 48),

              ElevatedButton.icon(
                onPressed: _isReading ? null : _loginWithQr,
                icon: Icon(_isReading ? Icons.hourglass_empty : Icons.qr_code_scanner),
                label: Text(_isReading ? 'Vérification...' : 'Se connecter avec QR code'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(20),
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey,
                  textStyle: const TextStyle(fontSize: 18),
                ),
              ),
              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(child: Divider(color: Colors.grey.shade300)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'OU',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ),
                  Expanded(child: Divider(color: Colors.grey.shade300)),
                ],
              ),
              const SizedBox(height: 24),

              OutlinedButton.icon(
                onPressed: _isReading ? null : _navigateToRegister,
                icon: const Icon(Icons.person_add),
                label: const Text('Créer un compte'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(20),
                  textStyle: const TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
