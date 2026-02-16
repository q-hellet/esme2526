import 'package:esme2526/domain/bet_use_case.dart';
import 'package:esme2526/models/bet.dart';
import 'package:esme2526/screens/bet_page.dart';
import 'package:flutter/material.dart';

/// Page de découverte des paris type Tinder : un pari à la fois,
/// croix = passer au suivant, cœur = aller placer le pari.
/// Affiche la liste complète des paris du catalogue (BetUseCase.getBets).
class BetDiscoveryPage extends StatefulWidget {
  const BetDiscoveryPage({super.key, this.onBetPlaced});

  final VoidCallback? onBetPlaced;

  @override
  State<BetDiscoveryPage> createState() => _BetDiscoveryPageState();
}

class _BetDiscoveryPageState extends State<BetDiscoveryPage> {
  final BetUseCase _betUseCase = BetUseCase();
  List<Bet> _allBets = [];
  bool _loading = true;
  String? _error;
  int _currentIndex = 0;

  // Swipe type Tinder : offset horizontal et seuil pour déclencher l'action
  double _dragDx = 0;
  static const double _swipeThreshold = 80;
  static const double _dragMax = 250;

  @override
  void initState() {
    super.initState();
    _loadBets();
  }

  void _goNext() {
    setState(() {
      _currentIndex = (_currentIndex + 1) % _allBets.length;
      _dragDx = 0;
    });
  }

  Future<void> _openBetPage(Bet bet) async {
    final controller = TextEditingController(text: '100');
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => BetPage(bet: bet, textEditingController: controller),
      ),
    );
    if (mounted) {
      widget.onBetPlaced?.call();
      _goNext();
    }
  }

  Future<void> _loadBets() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final bets = await _betUseCase.getBets();
      if (mounted) {
        setState(() {
          _allBets = bets;
          _loading = false;
          _currentIndex = 0;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  IconData _getIconForBet(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('politique') || lower.contains('élection')) return Icons.how_to_vote;
    if (lower.contains('cinéma') || lower.contains('oscar') || lower.contains('divertissement')) return Icons.movie;
    if (lower.contains('économie') || lower.contains('bourse') || lower.contains('bitcoin')) return Icons.trending_up;
    if (lower.contains('jo') || lower.contains('ski') || lower.contains('sport')) return Icons.ac_unit;
    return Icons.sports;
  }

  Color _getColorForBet(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('politique') || lower.contains('élection')) return Colors.blue.shade800;
    if (lower.contains('cinéma') || lower.contains('divertissement')) return Colors.indigo.shade700;
    if (lower.contains('économie') || lower.contains('bourse')) return Colors.green.shade700;
    if (lower.contains('jo') || lower.contains('ski')) return Colors.blue.shade300;
    return const Color(0xFF1A237E);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(child: Text('Erreur: $_error'));
    }
    if (_allBets.isEmpty) {
      return _buildEmptyState();
    }
    final index = _currentIndex.clamp(0, _allBets.length - 1);
    final bet = _allBets[index];
    return _buildCardStack(bet);
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.style, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 24),
            Text(
              'Aucun pari disponible',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardStack(Bet bet) {
    final icon = _getIconForBet(bet.title);
    final color = _getColorForBet(bet.title);
    final colorLight = color.withOpacity(0.3);

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Icônes croix / cœur en fond (apparaissent au swipe)
                if (_dragDx < 0)
                  Positioned(
                    left: 24,
                    child: Opacity(
                      opacity: (_dragDx.abs() / _swipeThreshold).clamp(0.0, 0.9),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.3),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.red, width: 3),
                        ),
                        child: const Icon(Icons.close, size: 48, color: Colors.red),
                      ),
                    ),
                  ),
                if (_dragDx > 0)
                  Positioned(
                    right: 24,
                    child: Opacity(
                      opacity: (_dragDx / _swipeThreshold).clamp(0.0, 0.9),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.3),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.green, width: 3),
                        ),
                        child: const Icon(Icons.favorite, size: 48, color: Colors.green),
                      ),
                    ),
                  ),
                // Carte swipeable
                GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    setState(() {
                      _dragDx += details.delta.dx;
                      _dragDx = _dragDx.clamp(-_dragMax, _dragMax);
                    });
                  },
                  onHorizontalDragEnd: (details) {
                    if (_dragDx < -_swipeThreshold) {
                      _goNext();
                    } else if (_dragDx > _swipeThreshold) {
                      setState(() => _dragDx = 0);
                      _openBetPage(bet);
                    } else {
                      setState(() => _dragDx = 0);
                    }
                  },
                  child: Transform.translate(
                    offset: Offset(_dragDx, 0),
                    child: Transform.rotate(
                      angle: _dragDx / 400,
                      child: Card(
                        elevation: 8,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: 2,
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [color, colorLight],
                                    ),
                                  ),
                                  child: Center(
                                    child: Icon(icon, size: 100, color: Colors.white),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Padding(
                                  padding: const EdgeInsets.all(20),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        bet.title,
                                        style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 12),
                                      Expanded(
                                        child: SingleChildScrollView(
                                          child: Text(
                                            bet.description,
                                            style: TextStyle(fontSize: 16, color: Colors.grey.shade700, height: 1.4),
                                            maxLines: 4,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF1A237E),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '${bet.displayOption1Label} x${bet.displayOption1Odds.toStringAsFixed(2)}',
                                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                                                textAlign: TextAlign.center,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                              decoration: BoxDecoration(
                                                color: Colors.indigo.shade400,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '${bet.displayOption2Label} x${bet.displayOption2Odds.toStringAsFixed(2)}',
                                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                                                textAlign: TextAlign.center,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildActionButton(
                icon: Icons.close,
                color: Colors.red,
                onTap: _goNext,
              ),
              const SizedBox(width: 24),
              _buildActionButton(
                icon: Icons.favorite,
                color: Colors.green,
                onTap: () => _openBetPage(bet),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color.withOpacity(0.15),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          child: Icon(icon, size: 40, color: color),
        ),
      ),
    );
  }
}
