import 'package:flutter/material.dart';
import 'package:esme2526/domain/card_auth_use_case.dart';
import 'package:esme2526/screens/qr_scanner_page.dart';
import 'package:esme2526/screens/show_my_qr_page.dart';

/// Page d'inscription avec association d'une carte à QR code (objet connecté).
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final CardAuthUseCase _cardAuthUseCase = CardAuthUseCase();
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  bool _isRegistering = false;
  String _statusMessage = 'Remplissez le formulaire pour créer votre compte. Un QR unique sera généré.';
  String? _errorMessage;

  /// Création de compte avec QR généré (option A).
  Future<void> _registerWithGeneratedQr() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isRegistering = true;
      _statusMessage = 'Création du compte en cours...';
      _errorMessage = null;
    });
    try {
      final result = await _cardAuthUseCase.registerNewUserWithGeneratedQr(
        name: _nameController.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => ShowMyQrPage(
            cardId: result.cardId,
            isAfterRegistration: true,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        final errorMessage = e.toString().replaceAll('Exception: ', '');
        setState(() {
          _errorMessage = errorMessage;
          _statusMessage = 'Erreur lors de la création du compte';
        });
        _showMessage('Erreur: $errorMessage');
      }
    } finally {
      if (mounted) setState(() => _isRegistering = false);
    }
  }

  /// Création avec un QR existant (scan).
  Future<void> _registerWithQr() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _statusMessage = 'Scannez le QR code de votre carte ou badge';
      _errorMessage = null;
    });
    final String? scanned = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (context) => const QrScannerPage(
          title: 'Associer une carte QR',
          hint: 'Visez le QR code de votre carte ou badge',
        ),
      ),
    );
    if (!mounted || scanned == null) return;
    setState(() {
      _isRegistering = true;
      _statusMessage = 'Création du compte en cours...';
    });
    try {
      final user = await _cardAuthUseCase.registerNewUserWithCardId(
        cardId: scanned,
        name: _nameController.text.trim(),
      );
      if (mounted) {
        setState(() => _statusMessage = 'Compte créé avec succès!');
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => ShowMyQrPage(
              cardId: scanned,
              isAfterRegistration: true,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final errorMessage = e.toString().replaceAll('Exception: ', '');
        setState(() {
          _errorMessage = errorMessage;
          _statusMessage = 'Erreur lors de la création du compte';
        });
        _showMessage('Erreur: $errorMessage');
      }
    } finally {
      if (mounted) setState(() => _isRegistering = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Créer un compte'),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.qr_code_scanner,
                  size: 80,
                  color: Colors.teal,
                ),
                const SizedBox(height: 24),

                const Text(
                  'Créer votre compte',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Un QR unique sera généré pour vous connecter et valider vos paris',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 32),

                if (_statusMessage.isNotEmpty)
                  Card(
                    color: _errorMessage != null
                        ? Colors.red.shade50
                        : _isRegistering
                            ? Colors.blue.shade50
                            : Colors.grey.shade100,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Icon(
                            _errorMessage != null
                                ? Icons.error
                                : _isRegistering
                                    ? Icons.hourglass_empty
                                    : Icons.info,
                            color: _errorMessage != null
                                ? Colors.red
                                : _isRegistering
                                    ? Colors.blue
                                    : Colors.grey,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _statusMessage,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _errorMessage != null
                                  ? Colors.red.shade900
                                  : _isRegistering
                                      ? Colors.blue.shade900
                                      : Colors.grey.shade700,
                            ),
                          ),
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.red.shade700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 32),

                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Pseudo',
                    hintText: 'Entrez votre pseudo',
                    prefixIcon: Icon(Icons.person),
                    border: OutlineInputBorder(),
                  ),
                  enabled: !_isRegistering,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Veuillez entrer votre pseudo';
                    }
                    if (value.trim().length < 2) {
                      return 'Le pseudo doit contenir au moins 2 caractères';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                if (!_isRegistering)
                  Card(
                    color: Colors.blue.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.info, color: Colors.blue.shade700),
                              const SizedBox(width: 8),
                              Text(
                                'Instructions :',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.blue.shade900,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Text('1. Remplissez le formulaire ci-dessus'),
                          const Text('2. Cliquez sur "Créer le compte"'),
                          const Text('3. Enregistrez le QR affiché (capture ou impression)'),
                          const Text('4. Utilisez ce QR pour vous connecter et valider vos paris'),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 32),

                ElevatedButton.icon(
                  onPressed: _isRegistering ? null : _registerWithGeneratedQr,
                  icon: Icon(
                    _isRegistering ? Icons.hourglass_empty : Icons.qr_code,
                  ),
                  label: Text(
                    _isRegistering
                        ? 'Création...'
                        : 'Créer le compte (QR généré)',
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _isRegistering ? null : _registerWithQr,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('J\'ai déjà un QR (scanner)'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                  ),
                ),

                const SizedBox(height: 16),

                TextButton.icon(
                  onPressed: _isRegistering
                      ? null
                      : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Retour à la connexion'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }
}
