import 'package:esme2526/domain/user_use_case.dart';
import 'package:esme2526/models/user.dart';
import 'package:esme2526/screens/bet_discovery_page.dart';
import 'package:esme2526/screens/games_page.dart';
import 'package:esme2526/screens/profile_widget.dart';
import 'package:esme2526/screens/user_bets_page.dart';
import 'package:flutter/material.dart';

class UserPage extends StatefulWidget {
  const UserPage({super.key});

  @override
  State<UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<UserPage> {
  int _selectedIndex = 0;
  late Future<User> _userFuture;

  @override
  void initState() {
    super.initState();
    UserUseCase userUseCase = UserUseCase();
    _userFuture = userUseCase.getUser();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<User>(
      future: _userFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: const Text('Chargement...'), backgroundColor: Colors.white),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Erreur'), backgroundColor: Colors.white),
            body: Center(child: Text('Erreur : ${snapshot.error}')),
          );
        }

        final user = snapshot.data!;

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.white,
            title: Text(user.name),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.token, color: Colors.amber.shade700, size: 22),
                      const SizedBox(width: 6),
                      Text(
                        '${user.wallet.tokens}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber.shade900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          body: _getBody(_selectedIndex, user),
          bottomNavigationBar: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            backgroundColor: const Color(0xFF1A237E),
            selectedItemColor: Colors.white,
            unselectedItemColor: Colors.white.withOpacity(.60),
            selectedFontSize: 14,
            unselectedFontSize: 14,
            currentIndex: _selectedIndex,
            onTap: (value) {
              print("Test BottomNavigationBar: $value");
              setState(() {
                _selectedIndex = value;
              });
              // Rafraîchir les jetons après le changement d'onglet (en dehors de setState)
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _refreshUser();
              });
            },
            items: [
              BottomNavigationBarItem(label: 'Paris', icon: Icon(Icons.style)),
              BottomNavigationBarItem(label: 'Mes paris', icon: Icon(Icons.sports_esports)),
              BottomNavigationBarItem(label: 'Jeux', icon: Icon(Icons.casino)),
              BottomNavigationBarItem(label: 'Profil', icon: Icon(Icons.person)),
            ],
          ),
        );
      },
    );
  }

  void _refreshUser() {
    setState(() {
      _userFuture = UserUseCase().getUser();
    });
  }

  Widget _getBody(int index, User user) {
    switch (index) {
      case 0:
        return BetDiscoveryPage(onBetPlaced: _refreshUser);
      case 1:
        return UserBetsPage(user: user);
      case 2:
        return GamesPage(onTokensUpdated: _refreshUser);
      case 3:
        return ProfileWidget(user: user, onProfileSaved: _refreshUser);
      default:
        return const Center(child: Text('Accueil'));
    }
  }
}
