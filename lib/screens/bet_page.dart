import 'package:esme2526/datas/user_repository_interface.dart';
import 'package:esme2526/domain/card_auth_use_case.dart';
import 'package:esme2526/domain/user_bet_case.dart';
import 'package:esme2526/domain/user_use_case.dart';
import 'package:esme2526/models/bet.dart';
import 'package:esme2526/models/user_bet.dart';
import 'package:esme2526/screens/qr_scanner_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class BetPage extends StatefulWidget {
  final Bet bet;
  final TextEditingController textEditingController;

  const BetPage({super.key, required this.bet, required this.textEditingController});

  @override
  State<BetPage> createState() => _BetPageState();
}

class _BetPageState extends State<BetPage> {
  /// 1 = option 1, 2 = option 2. Null = aucune sélection.
  int? _selectedOption;

  @override
  void initState() {
    super.initState();
    widget.textEditingController.text = '100';
  }

  double get _selectedOdds {
    if (_selectedOption == 1) return widget.bet.displayOption1Odds;
    if (_selectedOption == 2) return widget.bet.displayOption2Odds;
    return 0;
  }

  String get _selectedLabel {
    if (_selectedOption == 1) return widget.bet.displayOption1Label;
    if (_selectedOption == 2) return widget.bet.displayOption2Label;
    return '';
  }

  Future<bool> _confirmBetWithQr(BuildContext context) async {
    final user = await UserUseCase().getUser();
    final amount = int.parse(widget.textEditingController.text);

    if (user.wallet.tokens < amount) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Solde insuffisant. Vous avez ${user.wallet.tokens} jetons.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }

    final cardId = await CardAuthUseCase().getCardIdForUser(user.id);
    if (cardId == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Aucune carte QR associée. Allez dans Profil pour voir votre QR.'),
            duration: Duration(seconds: 4),
          ),
        );
      }
      return false;
    }
    if (!context.mounted) return false;
    final String? scanned = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (context) => const QrScannerPage(
          title: 'Valider le pari',
          hint: 'Scannez votre QR pour confirmer ce pari',
        ),
      ),
    );
    if (scanned == null) return false;
    if (scanned.trim() != cardId) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('QR invalide. Utilisez votre QR de connexion.'),
            duration: Duration(seconds: 3),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
    await UserBetCase().createUserBet(
      UserBet(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: user.id,
        betId: widget.bet.id,
        amount: amount,
        odds: _selectedOdds,
        payout: _selectedOdds * amount,
        createdAt: DateTime.now(),
      ),
    );
    final updatedUser = user.copyWith(
      wallet: user.wallet.copyWith(tokens: user.wallet.tokens - amount),
    );
    await UserRepositoryInterface.instance.saveUser(updatedUser);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final bet = widget.bet;
    return Scaffold(
      appBar: AppBar(title: Text(bet.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              bet.description,
              style: const TextStyle(fontSize: 16, height: 1.4),
            ),
            const SizedBox(height: 20),
            Text(
              'Choisissez votre réponse :',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _OptionTile(
              label: bet.displayOption1Label,
              odds: bet.displayOption1Odds,
              selected: _selectedOption == 1,
              onTap: () => setState(() => _selectedOption = 1),
            ),
            const SizedBox(height: 8),
            _OptionTile(
              label: bet.displayOption2Label,
              odds: bet.displayOption2Odds,
              selected: _selectedOption == 2,
              onTap: () => setState(() => _selectedOption = 2),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: widget.textEditingController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'Montant du pari',
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _selectedOption == null
                  ? null
                  : () async {
                      final amountStr = widget.textEditingController.text.trim();
                      final amount = int.tryParse(amountStr);
                      if (amount == null || amount <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Entrez un montant valide')),
                        );
                        return;
                      }
                      final gain = _selectedOdds * amount;
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Placer le pari'),
                          content: Text(
                            'Vous pariez sur « $_selectedLabel » à la cote ${_selectedOdds.toStringAsFixed(2)}.\n\n'
                            'Gain potentiel : ${gain.toStringAsFixed(2)} jetons\n\n'
                            'Scannez votre QR pour valider ce pari.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(false),
                              child: const Text('Annuler'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(true),
                              child: const Text('Scanner mon QR'),
                            ),
                          ],
                        ),
                      );
                      if (confirm != true || !context.mounted) return;
                      final success = await _confirmBetWithQr(context);
                      if (success && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Pari enregistré !')),
                        );
                        Navigator.of(context).pop();
                      }
                    },
              child: const Text('Placer le pari (validation QR)'),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String label;
  final double odds;
  final bool selected;
  final VoidCallback onTap;

  const _OptionTile({
    required this.label,
    required this.odds,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Theme.of(context).colorScheme.primaryContainer : null,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? Theme.of(context).colorScheme.primary : Colors.grey,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'x${odds.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
