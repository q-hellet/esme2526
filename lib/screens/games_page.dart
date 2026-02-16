import 'package:esme2526/screens/blackjack_page.dart';
import 'package:esme2526/screens/slot_machine_page.dart';
import 'package:flutter/material.dart';

/// Page principale des jeux disponibles.
class GamesPage extends StatefulWidget {
  final VoidCallback? onTokensUpdated;
  
  const GamesPage({super.key, this.onTokensUpdated});

  @override
  State<GamesPage> createState() => _GamesPageState();
}

class _GamesPageState extends State<GamesPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              const Text(
                'Jeux',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A237E),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Gagnez des jetons en jouant !',
                style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
              ),
              const SizedBox(height: 32),
              Expanded(
                child: ListView(
                  children: [
                    _buildGameCard(
                      context,
                      title: 'Blackjack',
                      description: '3 parties gratuites puis mise de 100 jetons. Faites un blackjack pour tourner la roue et multiplier vos gains !',
                      icon: Icons.casino,
                      color: Colors.green,
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => const BlackjackPage()),
                        );
                        // Rafraîchir les jetons après être revenu de la page (après le build)
                        if (widget.onTokensUpdated != null && mounted) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            widget.onTokensUpdated!();
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildGameCard(
                      context,
                      title: 'Machine à Sous',
                      description: '3 parties gratuites puis mise de 100 jetons. Alignez les symboles pour gagner des jetons !',
                      icon: Icons.casino_outlined,
                      color: Colors.purple,
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(builder: (context) => const SlotMachinePage()),
                        );
                        // Rafraîchir les jetons après être revenu de la page (après le build)
                        if (widget.onTokensUpdated != null && mounted) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            widget.onTokensUpdated!();
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGameCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 32, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, size: 20, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }
}
