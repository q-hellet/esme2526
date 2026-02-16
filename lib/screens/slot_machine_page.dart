import 'dart:math' as math;
import 'package:esme2526/datas/user_repository_interface.dart';
import 'package:esme2526/domain/user_use_case.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Page de machine à sous avec mise gratuite de 100 jetons.
class SlotMachinePage extends StatefulWidget {
  const SlotMachinePage({super.key});

  @override
  State<SlotMachinePage> createState() => _SlotMachinePageState();
}

class _SlotMachinePageState extends State<SlotMachinePage>
    with TickerProviderStateMixin {
  final UserUseCase _userUseCase = UserUseCase();
  final math.Random _random = math.Random();

  List<int> _reels = [0, 0, 0]; // Positions des 3 rouleaux
  bool _isSpinning = false;
  bool _gameStarted = false;
  int _winnings = 0;
  int _currentTokens = 0;
  int _freeGamesRemaining = 3;
  bool _isFreeGame = true;

  static const int _freeBet = 100; // Mise de 100 jetons
  static const String _freeGamesKey = 'slot_machine_free_games_remaining';
  
  // Symboles de la machine à sous
  static const List<String> _symbols = ['🍒', '🍋', '🍊', '🍇', '🔔', '⭐', '💎', '7️⃣'];
  static const List<int> _symbolValues = [10, 20, 30, 40, 50, 100, 200, 500]; // Valeurs des symboles

  late List<AnimationController> _reelControllers;
  late List<Animation<double>> _reelAnimations;

  @override
  void initState() {
    super.initState();
    _loadTokens();
    _loadFreeGames();
    // Initialiser les contrôleurs d'animation pour les 3 rouleaux
    _reelControllers = List.generate(3, (index) {
      return AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2000),
      );
    });
    _reelAnimations = _reelControllers.map((controller) {
      return Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: controller, curve: Curves.easeOut),
      );
    }).toList();
  }

  @override
  void dispose() {
    for (var controller in _reelControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadTokens() async {
    final user = await _userUseCase.getUser();
    if (mounted) {
      setState(() => _currentTokens = user.wallet.tokens);
    }
  }

  Future<void> _loadFreeGames() async {
    final prefs = await SharedPreferences.getInstance();
    final savedFreeGames = prefs.getInt(_freeGamesKey);
    if (savedFreeGames != null) {
      setState(() {
        _freeGamesRemaining = savedFreeGames;
        _isFreeGame = _freeGamesRemaining > 0;
      });
    } else {
      await prefs.setInt(_freeGamesKey, 3);
      setState(() {
        _freeGamesRemaining = 3;
        _isFreeGame = true;
      });
    }
  }

  Future<void> _saveFreeGames() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_freeGamesKey, _freeGamesRemaining);
  }

  Future<void> _decrementFreeGames() async {
    setState(() {
      _freeGamesRemaining--;
    });
    await _saveFreeGames();
    if (mounted && _freeGamesRemaining == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vous avez utilisé toutes vos parties gratuites ! Les prochaines parties utiliseront vos jetons.'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 4),
        ),
      );
    }
  }

  Future<void> _spin() async {
    // Vérifier si on peut jouer
    if (_freeGamesRemaining == 0 && _currentTokens < _freeBet) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vous n\'avez pas assez de jetons pour jouer !'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    if (_isSpinning) return;

    // Déduire les jetons seulement si ce n'est pas une partie gratuite
    if (_freeGamesRemaining == 0 && _currentTokens >= _freeBet) {
      try {
        final user = await _userUseCase.getUser();
        await UserRepositoryInterface.instance.addTokensToUser(
          user.id,
          -_freeBet,
        );
        await _loadTokens();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erreur: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
    }

    setState(() {
      _isSpinning = true;
      _winnings = 0;
      _isFreeGame = _freeGamesRemaining > 0;
    });

    // Lancer les animations des rouleaux avec des délais différents pour un effet réaliste
    for (int i = 0; i < 3; i++) {
      Future.delayed(Duration(milliseconds: i * 200), () {
        if (mounted) {
          _reelControllers[i].forward(from: 0);
        }
      });
    }

    // Attendre la fin des animations puis calculer les résultats
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) {
        setState(() {
          // Générer des résultats aléatoires
          _reels = [
            _random.nextInt(_symbols.length),
            _random.nextInt(_symbols.length),
            _random.nextInt(_symbols.length),
          ];
          _calculateWinnings();
          _isSpinning = false;
        });
        _addWinnings();
        // Décrémenter le compteur de parties gratuites
        if (_isFreeGame && _freeGamesRemaining > 0) {
          _decrementFreeGames();
        }
      }
    });
  }

  void _calculateWinnings() {
    // Vérifier les combinaisons gagnantes
    if (_reels[0] == _reels[1] && _reels[1] == _reels[2]) {
      // 3 symboles identiques
      _winnings = _symbolValues[_reels[0]];
    } else if (_reels[0] == _reels[1] || _reels[1] == _reels[2] || _reels[0] == _reels[2]) {
      // 2 symboles identiques
      int matchingSymbol = _reels[0] == _reels[1] ? _reels[0] : (_reels[1] == _reels[2] ? _reels[1] : _reels[0]);
      _winnings = (_symbolValues[matchingSymbol] * 0.3).round(); // 30% de la valeur pour 2 symboles
    } else {
      _winnings = 0;
    }
  }

  Future<void> _addWinnings() async {
    if (_winnings > 0) {
      try {
        final user = await _userUseCase.getUser();
        await UserRepositoryInterface.instance.addTokensToUser(
          user.id,
          _winnings,
        );
        await _loadTokens();
        
        if (mounted) {
          if (_isFreeGame && _freeGamesRemaining > 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Vous avez gagné $_winnings jetons ! (Partie gratuite - Parties restantes: $_freeGamesRemaining)'),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 4),
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Vous avez gagné $_winnings jetons !'),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Erreur: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } else if (_winnings == 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isFreeGame && _freeGamesRemaining > 0
              ? 'Pas de gain cette fois ! (Parties gratuites restantes: $_freeGamesRemaining)'
              : 'Pas de gain cette fois !'),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Rafraîchir les jetons avant de quitter la page
        await _loadTokens();
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
        title: const Text(
          'MACHINE À SOUS',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        backgroundColor: const Color(0xFF2C1810),
        foregroundColor: const Color(0xFFD4AF37),
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF2C1810),
                const Color(0xFF3D2817),
                const Color(0xFF2C1810),
              ],
            ),
            border: Border(
              bottom: BorderSide(
                color: const Color(0xFFD4AF37),
                width: 2,
              ),
            ),
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.2,
            colors: [
              const Color(0xFF0F5132),
              const Color(0xFF1A5F3F),
              const Color(0xFF0F5132),
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: FeltTexturePainter(),
                ),
              ),
              SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 16,
                    right: 16,
                    top: 16,
                    bottom: 16 + MediaQuery.of(context).padding.bottom,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Affichage des jetons
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF2C1810).withOpacity(0.7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFD4AF37),
                            width: 2.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.6),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        const Color(0xFFD4AF37),
                                        const Color(0xFFF4D03F),
                                        const Color(0xFFD4AF37),
                                      ],
                                    ),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFD4AF37).withOpacity(0.5),
                                        blurRadius: 8,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.casino,
                                    color: Color(0xFF2C1810),
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Text(
                                  'JETONS: $_currentTokens',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFD4AF37),
                                    letterSpacing: 1.5,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black54,
                                        blurRadius: 4,
                                        offset: Offset(1, 1),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (_freeGamesRemaining > 0) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade900.withOpacity(0.7),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.green.shade300,
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  'PARTIES GRATUITES: $_freeGamesRemaining',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade100,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      // Machine à sous
                      _buildCasinoTableSection(
                        title: 'MACHINE À SOUS',
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            // Les 3 rouleaux (largeur adaptée pour éviter overflow sur iPhone)
                            LayoutBuilder(
                              builder: (context, constraints) {
                                const gap = 6.0; // espace entre chaque rouleau
                                final maxW = constraints.maxWidth;
                                // 3 rouleaux + 4 espaces (gauche, entre, entre, droite)
                                final reelWidth = ((maxW - 4 * gap) / 3).clamp(70.0, 100.0);
                                final reelHeight = (reelWidth * 1.2).clamp(84.0, 120.0);
                                return Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(3, (index) {
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: gap / 2),
                                      child: _buildReel(index, width: reelWidth, height: reelHeight),
                                    );
                                  }),
                                );
                              },
                            ),
                            const SizedBox(height: 20),
                            // Résultat
                            if (_winnings > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade900.withOpacity(0.8),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFD4AF37),
                                    width: 2,
                                  ),
                                ),
                                child: Text(
                                  'GAINS: $_winnings JETONS',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFD4AF37),
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      // Bouton de lancement
                      _buildCasinoButton(
                        text: _freeGamesRemaining > 0
                            ? 'TOURNER\n(Partie gratuite - $_freeGamesRemaining restantes)'
                            : 'TOURNER\n(Mise: $_freeBet jetons)',
                        onPressed: _isSpinning ? null : _spin,
                        isPrimary: true,
                      ),
                      const SizedBox(height: 24),
                      // Tableau des gains
                      _buildCasinoTableSection(
                        title: 'TABLEAU DES GAINS',
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              _buildPayoutRow('3 symboles identiques', 'Valeur du symbole'),
                              const Divider(color: Color(0xFFD4AF37)),
                              _buildPayoutRow('2 symboles identiques', '30% de la valeur'),
                              const SizedBox(height: 12),
                              const Text(
                                'Symboles:',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFD4AF37),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 12,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: List.generate(_symbols.length, (index) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: const Color(0xFFD4AF37),
                                        width: 1,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          _symbols[index],
                                          style: const TextStyle(fontSize: 24),
                                        ),
                                        Text(
                                          '${_symbolValues[index]}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFFD4AF37),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ),
                            ],
                          ),
                        ),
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
    );
  }

  Widget _buildReel(int index, {double width = 100, double height = 120}) {
    return AnimatedBuilder(
      animation: _reelAnimations[index],
      builder: (context, child) {
        double offset = _reelAnimations[index].value * 1000;
        int currentSymbol = _reels[index];
        
        if (_isSpinning) {
          currentSymbol = (_random.nextInt(_symbols.length) + (offset / 100).floor()) % _symbols.length;
        }

        final fontSize = (width * 0.55).clamp(36.0, 60.0);
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFFD4AF37),
              width: 3,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.5),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Center(
            child: Text(
              _symbols[currentSymbol],
              style: TextStyle(fontSize: fontSize),
            ),
          ),
        );
      },
    );
  }

  Widget _buildPayoutRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFFD4AF37),
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCasinoTableSection({
    required String title,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2C1810).withOpacity(0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD4AF37),
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: 1,
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.black.withOpacity(0.3),
              Colors.transparent,
              Colors.black.withOpacity(0.2),
            ],
          ),
        ),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFFD4AF37),
                    const Color(0xFFF4D03F),
                    const Color(0xFFD4AF37),
                  ],
                ),
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFD4AF37).withOpacity(0.5),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2C1810),
                  letterSpacing: 2,
                ),
              ),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildCasinoButton({
    required String text,
    required VoidCallback? onPressed,
    required bool isPrimary,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: isPrimary
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFFD4AF37),
                  const Color(0xFFF4D03F),
                  const Color(0xFFD4AF37),
                ],
              )
            : null,
        color: isPrimary ? null : const Color(0xFF2C1810),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFD4AF37),
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 8,
            offset: const Offset(0, 4),
            spreadRadius: 1,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: onPressed == null
                    ? Colors.grey
                    : (isPrimary ? const Color(0xFF2C1810) : const Color(0xFFD4AF37)),
                letterSpacing: 1.5,
                shadows: [
                  Shadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 2,
                    offset: const Offset(1, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// CustomPainter pour créer une texture de feutre de casino
class FeltTexturePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withOpacity(0.05)
      ..strokeWidth = 1.0;

    for (double y = 0; y < size.height; y += 4) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        paint,
      );
    }

    final random = math.Random(42);
    final dotPaint = Paint()
      ..color = Colors.white.withOpacity(0.03)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 200; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      canvas.drawCircle(Offset(x, y), 1.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
