import 'dart:math' as math;
import 'package:esme2526/datas/user_repository_interface.dart';
import 'package:esme2526/domain/user_use_case.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Page de jeu Blackjack avec mise gratuite de 100 jetons.
/// Si blackjack → roue de multiplicateur pour multiplier les gains.
class BlackjackPage extends StatefulWidget {
  const BlackjackPage({super.key});

  @override
  State<BlackjackPage> createState() => _BlackjackPageState();
}

class _BlackjackPageState extends State<BlackjackPage>
    with TickerProviderStateMixin {
  final UserUseCase _userUseCase = UserUseCase();
  final math.Random _random = math.Random();

  List<int> _playerCards = [];
  List<List<int>> _playerHands = []; // Pour gérer le split (plusieurs mains)
  List<bool> _handDoubled = []; // Indique si chaque main a doublé (pour le split)
  int _currentHandIndex = 0; // Index de la main actuellement jouée
  List<int> _dealerCards = [];
  bool _gameStarted = false;
  bool _gameOver = false;
  String _gameResult = '';
  int _playerScore = 0;
  int _dealerScore = 0;
  bool _hasDoubled = false; // Indique si le joueur a doublé
  bool _hasSplit = false; // Indique si le joueur a fait un split
  bool _showingMultiplierWheel = false;
  bool _showingBlackjackTransition = false; // Transition avant la roue
  bool _showingResult = false; // Écran de résultat après la roue
  bool _dealerPlaying = false; // Indique si le croupier joue (après que le joueur reste)
  double? _multiplier;
  int _winnings = 0;
  int _currentTokens = 0;
  bool _initialDealComplete = false; // Indique si les 3 cartes initiales sont distribuées
  int _freeGamesRemaining = 3; // Nombre de parties gratuites restantes
  bool _isFreeGame = true; // Indique si la partie actuelle est gratuite

  static const int _freeBet = 100; // Mise gratuite de 100 jetons
  static const String _freeGamesKey = 'blackjack_free_games_remaining';

  @override
  void initState() {
    super.initState();
    _loadTokens();
    _loadFreeGames();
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
      // Première fois : initialiser à 3 parties gratuites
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

  Future<void> _loadTokens() async {
    final user = await _userUseCase.getUser();
    if (mounted) {
      setState(() => _currentTokens = user.wallet.tokens);
    }
  }

  int _getCardValue(int card) {
    int value = (card % 13) + 1;
    if (value == 1) return 11; // As vaut 11
    if (value > 10) return 10; // Valet, Dame, Roi valent 10
    return value;
  }

  String _getCardDisplay(int card) {
    int value = (card % 13) + 1;
    if (value == 1) return 'A';
    if (value == 11) return 'J';
    if (value == 12) return 'Q';
    if (value == 13) return 'K';
    return value.toString();
  }

  String _getCardSuit(int card) {
    final suits = ['♠', '♥', '♦', '♣'];
    return suits[(card / 13).floor()];
  }

  Color _getCardColor(int card) {
    final suitIndex = (card / 13).floor();
    return (suitIndex == 1 || suitIndex == 2) ? Colors.red : Colors.black;
  }

  int _calculateScore(List<int> cards) {
    int score = 0;
    int aces = 0;
    for (var card in cards) {
      int value = _getCardValue(card);
      if (value == 11) {
        aces++;
        score += 11;
      } else {
        score += value;
      }
    }
    while (score > 21 && aces > 0) {
      score -= 10;
      aces--;
    }
    return score;
  }

  int _dealCard() {
    // Distribution aléatoire réaliste comme dans un casino
    return _random.nextInt(52);
  }

  Future<void> _startGame() async {
    // Vérifier si on peut jouer (parties gratuites ou jetons suffisants)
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

    // Déduire les jetons seulement si ce n'est pas une partie gratuite
    if (_freeGamesRemaining == 0 && _currentTokens >= _freeBet) {
      try {
        final user = await _userUseCase.getUser();
        await UserRepositoryInterface.instance.addTokensToUser(
          user.id,
          -_freeBet, // Déduire la mise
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

    // Réinitialiser l'état
    setState(() {
      _playerCards = [];
      _playerHands = [];
      _handDoubled = [];
      _currentHandIndex = 0;
      _dealerCards = [];
      _gameStarted = true;
      _gameOver = false;
      _gameResult = '';
      _playerScore = 0;
      _dealerScore = 0;
      _hasDoubled = false;
      _hasSplit = false;
      _showingMultiplierWheel = false;
      _showingBlackjackTransition = false;
      _showingResult = false;
      _dealerPlaying = false;
      _multiplier = null;
      _winnings = 0;
      _isFreeGame = _freeGamesRemaining > 0;
      _initialDealComplete = false;
    });

    // Distribuer les cartes dans l'ordre : joueur → croupier → joueur
    _dealCardToPlayer(() {
      _dealCardToDealer(() {
        _dealCardToPlayer(() {
          // Après la distribution des 3 cartes initiales
          if (mounted) {
            setState(() {
              _initialDealComplete = true;
              _updateGameState();
            });
            // Vérifier blackjack avec un délai pour laisser voir le 21
            if (_playerScore == 21 && _playerCards.length == 2) {
              // Attendre 1.5 secondes pour laisser le joueur voir son blackjack
              Future.delayed(const Duration(milliseconds: 1500), () {
                if (mounted) {
                  _handleBlackjack();
                }
              });
            }
          }
        });
      });
    });
  }

  void _dealCardToPlayer(VoidCallback onComplete) {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        final newCard = _dealCard();
        setState(() {
          _playerCards = List<int>.from(_playerCards)..add(newCard);
          _updateGameState();
        });
        onComplete();
      }
    });
  }

  void _dealCardToDealer(VoidCallback onComplete) {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        final newCard = _dealCard();
        setState(() {
          _dealerCards = List<int>.from(_dealerCards)..add(newCard);
          _updateGameState();
        });
        onComplete();
      }
    });
  }

  void _dealCardWithAnimation(List<int> targetList, VoidCallback onComplete) {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        final newCard = _dealCard();
        setState(() {
          if (targetList == _playerCards) {
            _playerCards = List<int>.from(_playerCards)..add(newCard);
            // Si on a split, mettre à jour aussi la main correspondante
            if (_hasSplit && _currentHandIndex < _playerHands.length) {
              _playerHands[_currentHandIndex] = List<int>.from(_playerHands[_currentHandIndex])..add(newCard);
            }
          } else if (targetList == _dealerCards) {
            _dealerCards = List<int>.from(_dealerCards)..add(newCard);
          } else {
            // C'est une des mains du split
            final handIndex = _playerHands.indexWhere((hand) => identical(hand, targetList));
            if (handIndex != -1) {
              _playerHands[handIndex] = List<int>.from(_playerHands[handIndex])..add(newCard);
              if (handIndex == _currentHandIndex) {
                _playerCards = _playerHands[_currentHandIndex];
              }
            }
          }
          _updateGameState();
        });
        onComplete();
      }
    });
  }

  void _updateGameState() {
    _playerScore = _calculateScore(_playerCards);
    if (_dealerCards.isNotEmpty) {
      _dealerScore = _calculateScore([_dealerCards[0]]);
    }
  }

  bool _canSplit() {
    // Peut split si on a exactement 2 cartes de même valeur et qu'on n'a pas déjà split
    if (_playerCards.length != 2 || _hasSplit) return false;
    final card1Value = _getCardValue(_playerCards[0]);
    final card2Value = _getCardValue(_playerCards[1]);
    // Les As comptent toujours comme 11 pour le split
    return card1Value == card2Value;
  }

  bool _canDouble() {
    // Peut doubler si on a exactement 2 cartes et qu'on n'a pas déjà doublé
    return _playerCards.length == 2 && !_hasDoubled && !_hasSplit;
  }

  void _split() {
    if (!_canSplit() || _gameOver || !_initialDealComplete) return;
    setState(() {
      _hasSplit = true;
      // Créer deux mains avec une carte chacune
      _playerHands = [
        [_playerCards[0]],
        [_playerCards[1]],
      ];
      _handDoubled = [false, false]; // Aucune main n'a doublé au début
      _playerCards = _playerHands[_currentHandIndex];
      // Distribuer une carte à chaque main
      _dealCardWithAnimation(_playerHands[0], () {
        _dealCardWithAnimation(_playerHands[1], () {
          setState(() {
            _playerCards = _playerHands[_currentHandIndex];
            _updateGameState();
          });
        });
      });
    });
  }

  void _double() {
    if (!_canDouble() || _gameOver || !_initialDealComplete) return;
    setState(() {
      _hasDoubled = true;
      if (_hasSplit) {
        _handDoubled[_currentHandIndex] = true;
      }
    });
    // Distribuer une seule carte puis rester automatiquement
    _dealCardWithAnimation(_playerCards, () {
      final score = _calculateScore(_playerCards);
      if (score > 21) {
        if (_hasSplit && _currentHandIndex < _playerHands.length - 1) {
          // Passer à la main suivante
          _nextHand();
        } else {
          _endGame('Vous avez dépassé 21 ! Vous perdez.');
        }
      } else {
        // Rester automatiquement après avoir doublé
        if (_hasSplit && _currentHandIndex < _playerHands.length - 1) {
          _nextHand();
        } else {
          setState(() {
            _dealerPlaying = true;
          });
          _playDealer();
        }
      }
    });
  }

  void _nextHand() {
    if (_currentHandIndex < _playerHands.length - 1) {
      setState(() {
        _currentHandIndex++;
        _playerCards = _playerHands[_currentHandIndex];
        _hasDoubled = _handDoubled[_currentHandIndex]; // Utiliser l'état de cette main
        _updateGameState();
      });
    } else {
      // Toutes les mains sont terminées, le croupier joue
      setState(() {
        _dealerPlaying = true;
      });
      _playDealer();
    }
  }

  void _hit() {
    if (_gameOver || !_initialDealComplete) return;
    _dealCardWithAnimation(_playerCards, () {
      final score = _calculateScore(_playerCards);
      if (score > 21) {
        if (_hasSplit && _currentHandIndex < _playerHands.length - 1) {
          // Passer à la main suivante
          _nextHand();
        } else {
          _endGame('Vous avez dépassé 21 ! Vous perdez.');
        }
      } else {
        setState(() {
          _updateGameState();
        });
      }
    });
  }

  void _stand() {
    if (_gameOver || !_initialDealComplete) return;
    if (_hasSplit && _currentHandIndex < _playerHands.length - 1) {
      // Passer à la main suivante
      _nextHand();
    } else {
      setState(() {
        _dealerPlaying = true; // Le croupier commence à jouer, sa deuxième carte devient visible
      });
      _playDealer();
    }
  }

  void _playDealer() {
    // Distribuer la deuxième carte du croupier si elle n'existe pas encore
    if (_dealerCards.length == 1) {
      _dealCardWithAnimation(_dealerCards, () {
        setState(() {
          _dealerScore = _calculateScore(_dealerCards);
        });
        _dealerDraw();
      });
    } else {
      setState(() {
        _dealerScore = _calculateScore(_dealerCards);
      });
      _dealerDraw();
    }
  }

  void _dealerDraw() {
    if (_dealerScore >= 17) {
      _endGame(null);
      return;
    }
    _dealCardWithAnimation(_dealerCards, () {
      setState(() {
        _dealerScore = _calculateScore(_dealerCards);
      });
      _dealerDraw();
    });
  }

  void _handleBlackjack() {
    setState(() {
      _gameOver = true;
      _showingBlackjackTransition = true;
    });
    // Attendre 2 secondes puis lancer la roue
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _showingBlackjackTransition = false;
          _showingMultiplierWheel = true;
        });
      }
    });
  }

  void _endGame(String? message) {
    setState(() {
      _gameOver = true;
      _dealerScore = _calculateScore(_dealerCards);
      
      if (_hasSplit) {
        // Calculer les gains pour chaque main
        int totalWinnings = 0;
        List<String> results = [];
        for (int i = 0; i < _playerHands.length; i++) {
          final handScore = _calculateScore(_playerHands[i]);
          // Sauvegarder temporairement l'état de double pour cette main
          final wasDoubled = _hasDoubled;
          _hasDoubled = _handDoubled[i];
          final handWinnings = _calculateHandWinnings(handScore, _dealerScore);
          _hasDoubled = wasDoubled; // Restaurer
          totalWinnings += handWinnings;
          results.add('Main ${i + 1}: ${_getHandResult(handScore, _dealerScore)}');
        }
        _winnings = totalWinnings;
        _gameResult = results.join('\n');
        _playerScore = _calculateScore(_playerHands[_currentHandIndex]);
      } else {
        _playerScore = _calculateScore(_playerCards);
        if (message != null) {
          _gameResult = message;
          _winnings = 0;
        } else {
          _winnings = _calculateHandWinnings(_playerScore, _dealerScore);
          _gameResult = _getHandResult(_playerScore, _dealerScore);
        }
      }
    });
    _addWinnings();
    // Décrémenter le compteur de parties gratuites même si on a perdu
    if (_isFreeGame && _freeGamesRemaining > 0) {
      _decrementFreeGames();
    }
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

  int _calculateHandWinnings(int playerScore, int dealerScore) {
    int baseWinnings = 0;
    if (playerScore > 21) return 0;
    if (dealerScore > 21) baseWinnings = _freeBet * 2;
    else if (playerScore > dealerScore) baseWinnings = _freeBet * 2;
    else if (playerScore < dealerScore) return 0;
    else baseWinnings = _freeBet; // Égalité
    
    // Si on a doublé, doubler les gains
    if (_hasDoubled) {
      return baseWinnings * 2;
    }
    return baseWinnings;
  }

  String _getHandResult(int playerScore, int dealerScore) {
    if (playerScore > 21) return 'Dépassé 21';
    if (dealerScore > 21) return 'Croupier dépassé - Gagné !';
    if (playerScore > dealerScore) return 'Gagné !';
    if (playerScore < dealerScore) return 'Perdu';
    return 'Égalité';
  }

  void _onMultiplierSelected(double multiplier) {
    setState(() {
      _multiplier = multiplier;
      _winnings = (_freeBet * multiplier).round();
      _showingMultiplierWheel = false;
      _showingResult = true;
    });
  }

  Future<void> _confirmWinnings() async {
    await _addWinnings();
    // Décrémenter le compteur de parties gratuites après un blackjack
    if (_isFreeGame && _freeGamesRemaining > 0) {
      await _decrementFreeGames();
    }
    if (mounted) {
      setState(() {
        _showingResult = false;
        _gameStarted = false;
        _gameOver = false;
        _gameResult = '';
        _dealerPlaying = false;
        _playerCards = [];
        _playerHands = [];
        _currentHandIndex = 0;
        _dealerCards = [];
        _multiplier = null;
        _winnings = 0;
        _hasDoubled = false;
        _hasSplit = false;
        _isFreeGame = _freeGamesRemaining > 0;
        _initialDealComplete = false;
      });
    }
  }

  Future<void> _addWinnings() async {
    if (_winnings > 0) {
      try {
        // Ajouter les gains réels, que ce soit une partie gratuite ou payante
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
          'BLACKJACK',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        backgroundColor: const Color(0xFF2C1810), // Bois foncé
        foregroundColor: const Color(0xFFD4AF37), // Or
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
      body: _showingResult
          ? _buildResultScreen()
          : _showingBlackjackTransition
              ? _buildBlackjackTransition()
              : _showingMultiplierWheel
                  ? _buildMultiplierWheel()
                  : Container(
                      decoration: BoxDecoration(
                        // Fond vert feutre de casino avec dégradé radial
                        gradient: RadialGradient(
                          center: Alignment.center,
                          radius: 1.2,
                          colors: [
                            const Color(0xFF0F5132), // Vert feutre foncé
                            const Color(0xFF1A5F3F),
                            const Color(0xFF0F5132),
                          ],
                        ),
                      ),
                      child: SafeArea(
                        child: Stack(
                          children: [
                            // Texture du feutre en arrière-plan
                            Positioned.fill(
                              child: CustomPaint(
                                painter: FeltTexturePainter(),
                              ),
                            ),
                            // Contenu principal - défilement pour tout faire rentrer sur iPhone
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
                                    // Affichage des jetons avec style casino
                                    Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF2C1810), // Bois foncé
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: const Color(0xFFD4AF37), // Or
                                          width: 2.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.6),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                            spreadRadius: 1,
                                          ),
                                          BoxShadow(
                                            color: const Color(0xFFD4AF37).withOpacity(0.3),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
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
                                                  color: Color(0xFFD4AF37), // Or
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
                                    const SizedBox(height: 24),
                                    // Zone du croupier avec style casino
                                    _buildCasinoTableSection(
                                      title: 'CROUPIER',
                                      child: SizedBox(
                                        height: 120,
                                        child: _dealerCards.isEmpty
                                            ? const Center(
                                                child: Text(
                                                  'En attente...',
                                                  style: TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 16,
                                                    fontStyle: FontStyle.italic,
                                                  ),
                                                ),
                                              )
                                            : Row(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: _dealerCards.asMap().entries.map((entry) {
                                                  final index = entry.key;
                                                  final card = entry.value;
                                                  final isHidden = index == 1 && !_gameOver && !_dealerPlaying && _dealerCards.length > 1;
                                                  return Padding(
                                                    padding: const EdgeInsets.only(right: 12.0),
                                                    child: PlayingCard(
                                                      key: ValueKey('dealer_${index}_$card'),
                                                      card: card,
                                                      isHidden: isHidden,
                                                      index: index,
                                                      isPlayer: false,
                                                    ),
                                                  );
                                                }).toList(),
                                              ),
                                      ),
                                      score: _gameStarted ? (_gameOver ? _dealerScore.toString() : '?') : null,
                                    ),
                                    const SizedBox(height: 24),
                                    // Zone du joueur avec style casino
                                    _buildCasinoTableSection(
                                      title: 'VOS CARTES',
                                      child: SizedBox(
                                        height: _hasSplit ? 200 : 120,
                                        child: _playerCards.isEmpty
                                            ? const Center(
                                                child: Text(
                                                  'En attente des cartes...',
                                                  style: TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 16,
                                                    fontStyle: FontStyle.italic,
                                                  ),
                                                ),
                                              )
                                            : _hasSplit
                                                ? SingleChildScrollView(
                                                    scrollDirection: Axis.vertical,
                                                    child: Column(
                                                      mainAxisAlignment: MainAxisAlignment.start,
                                                      children: _playerHands.asMap().entries.map((handEntry) {
                                                        final handIndex = handEntry.key;
                                                        final hand = handEntry.value;
                                                        final isCurrentHand = handIndex == _currentHandIndex;
                                                        return Padding(
                                                          padding: const EdgeInsets.only(bottom: 16.0),
                                                          child: Column(
                                                            children: [
                                                              if (_playerHands.length > 1)
                                                                Padding(
                                                                  padding: const EdgeInsets.only(bottom: 8.0),
                                                                  child: Container(
                                                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                                                    decoration: BoxDecoration(
                                                                      color: isCurrentHand ? const Color(0xFFD4AF37) : Colors.white24,
                                                                      borderRadius: BorderRadius.circular(12),
                                                                      border: Border.all(
                                                                        color: const Color(0xFFD4AF37),
                                                                        width: 1.5,
                                                                      ),
                                                                    ),
                                                                    child: Text(
                                                                      'MAIN ${handIndex + 1}',
                                                                      style: TextStyle(
                                                                        fontSize: 12,
                                                                        fontWeight: FontWeight.bold,
                                                                        color: isCurrentHand ? const Color(0xFF2C1810) : const Color(0xFFD4AF37),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              Row(
                                                                mainAxisAlignment: MainAxisAlignment.center,
                                                                children: hand.asMap().entries.map((entry) {
                                                                  return Padding(
                                                                    padding: const EdgeInsets.only(right: 12.0),
                                                                    child: PlayingCard(
                                                                      key: ValueKey('player_hand${handIndex}_${entry.key}_${entry.value}'),
                                                                      card: entry.value,
                                                                      isHidden: false,
                                                                      index: entry.key,
                                                                      isPlayer: true,
                                                                    ),
                                                                  );
                                                                }).toList(),
                                                              ),
                                                            ],
                                                          ),
                                                        );
                                                      }).toList(),
                                                    ),
                                                  )
                                                : Row(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: _playerCards.asMap().entries.map((entry) {
                                                      return Padding(
                                                        padding: const EdgeInsets.only(right: 12.0),
                                                        child: PlayingCard(
                                                          key: ValueKey('player_${entry.key}_${entry.value}'),
                                                          card: entry.value,
                                                          isHidden: false,
                                                          index: entry.key,
                                                          isPlayer: true,
                                                        ),
                                                      );
                                                    }).toList(),
                                                  ),
                                      ),
                                      score: _playerScore > 0 ? _playerScore.toString() : null,
                                      scoreColor: _playerScore > 21 ? Colors.red.shade300 : const Color(0xFFD4AF37),
                                    ),
                                    const SizedBox(height: 24),
                                    // Résultat avec style casino
                                    if (_gameResult.isNotEmpty)
                                      Container(
                                        decoration: BoxDecoration(
                                          color: _winnings > 0
                                              ? Colors.green.shade900.withOpacity(0.8)
                                              : Colors.red.shade900.withOpacity(0.8),
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(
                                            color: const Color(0xFFD4AF37),
                                            width: 2.5,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(0.5),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        padding: const EdgeInsets.all(20.0),
                                        child: Column(
                                          children: [
                                            Text(
                                              _gameResult,
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                                letterSpacing: 1.2,
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                            if (_multiplier != null) ...[
                                              const SizedBox(height: 8),
                                              Text(
                                                'Multiplicateur: ${_multiplier!.toStringAsFixed(2)}x',
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  color: Color(0xFFD4AF37),
                                                ),
                                              ),
                                            ],
                                            if (_winnings > 0) ...[
                                              const SizedBox(height: 8),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFD4AF37),
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  'GAINS: $_winnings JETONS',
                                                  style: const TextStyle(
                                                    fontSize: 20,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFF2C1810),
                                                    letterSpacing: 1.5,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    const SizedBox(height: 24),
                                    // Boutons avec style casino doré
                                    if (!_gameStarted)
                                      _buildCasinoButton(
                                        text: _freeGamesRemaining > 0
                                            ? 'LANCER LA PARTIE\n(Partie gratuite - $_freeGamesRemaining restantes)'
                                            : 'LANCER LA PARTIE\n(Mise: $_freeBet jetons)',
                                        onPressed: _startGame,
                                        isPrimary: true,
                                      )
                                    else if (!_initialDealComplete)
                                      Padding(
                                        padding: const EdgeInsets.all(24.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const CircularProgressIndicator(
                                              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFD4AF37)),
                                            ),
                                            const SizedBox(height: 16),
                                            const Text(
                                              'Distribution des cartes...',
                                              style: TextStyle(
                                                color: Color(0xFFD4AF37),
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    else if (!_gameOver)
                                      Wrap(
                                        spacing: 12,
                                        runSpacing: 12,
                                        alignment: WrapAlignment.center,
                                        children: [
                                          _buildCasinoButton(
                                            text: 'TIRER',
                                            onPressed: _hit,
                                            isPrimary: false,
                                          ),
                                          _buildCasinoButton(
                                            text: 'RESTER',
                                            onPressed: _stand,
                                            isPrimary: false,
                                          ),
                                          if (_canDouble())
                                            _buildCasinoButton(
                                              text: 'DOUBLE',
                                              onPressed: _double,
                                              isPrimary: false,
                                              color: Colors.orange.shade700,
                                            ),
                                          if (_canSplit())
                                            _buildCasinoButton(
                                              text: 'SPLIT',
                                              onPressed: _split,
                                              isPrimary: false,
                                              color: Colors.purple.shade700,
                                            ),
                                        ],
                                      )
                                    else
                                      _buildCasinoButton(
                                        text: 'NOUVELLE PARTIE',
                                        onPressed: () {
                                          setState(() {
                                            _gameStarted = false;
                                            _gameOver = false;
                                            _gameResult = '';
                                            _playerCards = [];
                                            _dealerCards = [];
                                            _multiplier = null;
                                            _winnings = 0;
                                            _initialDealComplete = false;
                                            _showingBlackjackTransition = false;
                                            _showingResult = false;
                                            _showingMultiplierWheel = false;
                                            _dealerPlaying = false;
                            _hasDoubled = false;
                            _hasSplit = false;
                            _playerHands = [];
                            _handDoubled = [];
                            _currentHandIndex = 0;
                            _isFreeGame = _freeGamesRemaining > 0;
                          });
                        },
                                        isPrimary: true,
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

  /// Construit une section de table de casino avec bordures dorées
  Widget _buildCasinoTableSection({
    required String title,
    required Widget child,
    String? score,
    Color? scoreColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2C1810).withOpacity(0.7), // Bois foncé semi-transparent
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFD4AF37), // Or
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: 1,
          ),
          BoxShadow(
            color: const Color(0xFFD4AF37).withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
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
            // Titre avec style casino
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
            if (score != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: scoreColor ?? const Color(0xFFD4AF37),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  'SCORE: $score',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: scoreColor ?? const Color(0xFFD4AF37),
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Construit un bouton avec style casino doré
  Widget _buildCasinoButton({
    required String text,
    required VoidCallback onPressed,
    required bool isPrimary,
    Color? color,
  }) {
    final buttonColor = color ?? (isPrimary ? const Color(0xFFD4AF37) : const Color(0xFF2C1810));
    final textColor = isPrimary ? const Color(0xFF2C1810) : const Color(0xFFD4AF37);
    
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
        color: isPrimary ? null : buttonColor,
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
          BoxShadow(
            color: const Color(0xFFD4AF37).withOpacity(0.3),
            blurRadius: 6,
            offset: const Offset(0, 2),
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
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: textColor,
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

  Widget _buildBlackjackTransition() {
    return Container(
      color: Colors.black87,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                bottom: MediaQuery.of(context).padding.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    '🎉',
                    style: TextStyle(fontSize: 80),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'BLACKJACK !',
                    style: TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Préparez-vous à tourner la roue...',
                    style: TextStyle(
                      fontSize: 20,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResultScreen() {
    return Container(
      color: Colors.green.shade50,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: 24 + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.celebration,
                    size: 80,
                    color: Colors.green,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Multiplicateur gagné !',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.green, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withOpacity(0.3),
                          blurRadius: 12,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_multiplier!.toStringAsFixed(2)}x',
                          style: const TextStyle(
                            fontSize: 64,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Gains: $_winnings jetons',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 48),
                  ElevatedButton(
                    onPressed: _confirmWinnings,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                    ),
                    child: const Text(
                      'OK - Recevoir les gains',
                      style: TextStyle(fontSize: 20, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMultiplierWheel() {
    return MultiplierWheel(
      onMultiplierSelected: _onMultiplierSelected,
    );
  }
}

/// Widget pour afficher une carte de jeu avec animation.
class PlayingCard extends StatefulWidget {
  final int card;
  final bool isHidden;
  final int index;
  final bool isPlayer; // true pour joueur (slide depuis gauche), false pour croupier (slide depuis droite)

  const PlayingCard({
    super.key,
    required this.card,
    required this.isHidden,
    required this.index,
    this.isPlayer = true,
  });

  @override
  State<PlayingCard> createState() => _PlayingCardState();
}

class _PlayingCardState extends State<PlayingCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<double> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
    _rotationAnimation = Tween<double>(begin: -0.2, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    // Animation de slide : depuis la gauche (-200) pour joueur, depuis la droite (+200) pour croupier
    _slideAnimation = Tween<double>(
      begin: widget.isPlayer ? -200.0 : 200.0,
      end: 0.0,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _getCardDisplay(int card) {
    int value = (card % 13) + 1;
    if (value == 1) return 'A';
    if (value == 11) return 'J';
    if (value == 12) return 'Q';
    if (value == 13) return 'K';
    return value.toString();
  }

  String _getCardSuit(int card) {
    final suits = ['♠', '♥', '♦', '♣'];
    return suits[(card / 13).floor()];
  }

  Color _getCardColor(int card) {
    final suitIndex = (card / 13).floor();
    return (suitIndex == 1 || suitIndex == 2) ? Colors.red : Colors.black;
  }

  @override
  Widget build(BuildContext context) {
    Widget cardWidget;
    
    if (widget.isHidden) {
      cardWidget = Container(
        width: 75,
        height: 105,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.blue.shade900,
              Colors.blue.shade800,
              Colors.blue.shade900,
            ],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.white.withOpacity(0.3),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.6),
              blurRadius: 8,
              offset: const Offset(0, 4),
              spreadRadius: 1,
            ),
            BoxShadow(
              color: Colors.blue.shade900.withOpacity(0.5),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Center(
          child: Text(
            '?',
            style: TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.bold,
              shadows: [
                Shadow(
                  color: Colors.black54,
                  blurRadius: 4,
                  offset: Offset(1, 1),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      cardWidget = Container(
        width: 75,
        height: 105,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.black87,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 10,
              offset: const Offset(0, 5),
              spreadRadius: 1,
            ),
            BoxShadow(
              color: Colors.white.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(-2, -2),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 6,
              offset: const Offset(2, 2),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Valeur en haut à gauche
            Positioned(
              top: 2,
              left: 2,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _getCardDisplay(widget.card),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: _getCardColor(widget.card),
                    ),
                  ),
                  Text(
                    _getCardSuit(widget.card),
                    style: TextStyle(
                      fontSize: 12,
                      color: _getCardColor(widget.card),
                    ),
                  ),
                ],
              ),
            ),
            // Symbole au centre
            Center(
              child: Text(
                _getCardSuit(widget.card),
                style: TextStyle(
                  fontSize: 24,
                  color: _getCardColor(widget.card),
                ),
              ),
            ),
            // Valeur en bas à droite (inversée)
            Positioned(
              bottom: 2,
              right: 2,
              child: Transform.rotate(
                angle: 3.14159,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _getCardDisplay(widget.card),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: _getCardColor(widget.card),
                      ),
                    ),
                    Text(
                      _getCardSuit(widget.card),
                      style: TextStyle(
                        fontSize: 12,
                        color: _getCardColor(widget.card),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Appliquer les animations : slide, scale et rotation
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_slideAnimation.value, 0),
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: Transform.rotate(
              angle: _rotationAnimation.value,
              child: cardWidget,
            ),
          ),
        );
      },
    );
  }
}

/// Roue de multiplicateur pour les blackjacks.
class MultiplierWheel extends StatefulWidget {
  final Function(double) onMultiplierSelected;

  const MultiplierWheel({super.key, required this.onMultiplierSelected});

  @override
  State<MultiplierWheel> createState() => _MultiplierWheelState();
}

class _MultiplierWheelState extends State<MultiplierWheel>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _rotationAnimation;
  final math.Random _random = math.Random();
  double _finalRotation = 0;
  bool _isSpinning = false;

  final List<double> _multipliers = [2.0, 2.5, 3.0, 3.5, 4.0, 5.0];
  final int _sections = 6;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    _rotationAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.decelerate),
    );
    _controller.addListener(() {
      setState(() {});
    });
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && _isSpinning) {
        _isSpinning = false;
        _calculateResult();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _spin());
  }

  void _spin() {
    if (_isSpinning) return;
    setState(() {
      _isSpinning = true;
      _finalRotation = (_random.nextDouble() * 360) + (1080 + _random.nextDouble() * 720);
    });
    _controller.reset();
    _controller.forward();
  }

  void _calculateResult() {
    double normalizedRotation = _finalRotation % 360;
    int sectionIndex = ((360 - normalizedRotation) / (360 / _sections)).floor() % _sections;
    double multiplier = _multipliers[sectionIndex];

    Future.delayed(const Duration(milliseconds: 500), () {
      widget.onMultiplierSelected(multiplier);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentRotation = _isSpinning
        ? _rotationAnimation.value * _finalRotation
        : _finalRotation;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Roue de Multiplicateur'),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              bottom: 16 + MediaQuery.of(context).padding.bottom,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    '🎉 BLACKJACK ! 🎉',
                    style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.green),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tournez la roue pour multiplier vos gains !',
                    style: TextStyle(fontSize: 18),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.rotate(
                        angle: currentRotation * (3.14159 / 180),
                        child: Container(
                          width: 300,
                          height: 300,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.black, width: 4),
                          ),
                          child: CustomPaint(
                            painter: WheelPainter(_multipliers),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 0,
                        child: Container(
                          width: 0,
                          height: 0,
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: Colors.red, width: 30),
                              left: BorderSide(color: Colors.transparent, width: 15),
                              right: BorderSide(color: Colors.transparent, width: 15),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 48),
                  if (_isSpinning)
                    const CircularProgressIndicator()
                  else
                    const Text(
                      'Calcul des gains...',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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

class WheelPainter extends CustomPainter {
  final List<double> multipliers;

  WheelPainter(this.multipliers);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final sectionAngle = (2 * 3.14159) / multipliers.length;

    final colors = [
      Colors.red.shade300,
      Colors.orange.shade300,
      Colors.yellow.shade300,
      Colors.green.shade300,
      Colors.blue.shade300,
      Colors.purple.shade300,
    ];

    for (int i = 0; i < multipliers.length; i++) {
      final paint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        i * sectionAngle - 3.14159 / 2,
        sectionAngle,
        true,
        paint,
      );

      final textPainter = TextPainter(
        text: TextSpan(
          text: '${multipliers[i]}x',
          style: const TextStyle(
            color: Colors.black,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      final angle = i * sectionAngle + sectionAngle / 2 - 3.14159 / 2;
      final textX = center.dx + (radius * 0.6) * math.cos(angle) - textPainter.width / 2;
      final textY = center.dy + (radius * 0.6) * math.sin(angle) - textPainter.height / 2;
      textPainter.paint(canvas, Offset(textX, textY));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// CustomPainter pour créer une texture de feutre de casino
class FeltTexturePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withOpacity(0.05)
      ..strokeWidth = 1.0;

    // Créer un motif de lignes subtiles pour simuler la texture du feutre
    for (double y = 0; y < size.height; y += 4) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        paint,
      );
    }

    // Ajouter quelques points aléatoires pour plus de réalisme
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
