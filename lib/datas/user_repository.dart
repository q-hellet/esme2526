import 'dart:convert';
import 'package:uuid/uuid.dart';

import 'package:esme2526/datas/bet_repository_hive.dart';
import 'package:esme2526/datas/user_repository_interface.dart';
import 'package:esme2526/models/bet.dart';
import 'package:esme2526/models/user.dart';
import 'package:esme2526/models/wallet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserRepository implements UserRepositoryInterface {
  static const String _currentUserIdKey = 'current_user_id';
  static const String _userIdsListKey = 'user_ids_list';
  final _uuid = const Uuid();
  @override
  Future<User> getUser() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final currentUserId = prefs.getString(_currentUserIdKey);
    
    if (currentUserId == null) {
      throw Exception('Aucun utilisateur connecté');
    }
    
    return getUserById(currentUserId);
  }

  @override
  Future<User> getUserById(String userId) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();

    // Charger les données utilisateur avec préfixe userId
    final imgProfilUrl = prefs.getString('${userId}_imgProfilUrl') ?? '😀';
    final name = prefs.getString('${userId}_name') ?? "";
    final walletJson = prefs.getString('${userId}_wallet');
    final inProgressBetIds = prefs.getStringList('${userId}_inProgressBets') ?? [];
    final completedBetIds = prefs.getStringList('${userId}_completedBets') ?? [];
    final canceledBetIds = prefs.getStringList('${userId}_canceledBets') ?? [];
    final wishlistedBetIds = prefs.getStringList('${userId}_wishlistedBets') ?? [];

    // Parse wallet
    Wallet wallet;
    if (walletJson != null) {
      final walletMap = jsonDecode(walletJson) as Map<String, dynamic>;
      wallet = Wallet.fromJson(walletMap);
    } else {
      wallet = Wallet(id: userId, tokens: 1000);
    }

    // Get bet objects from repository
    final allBets = await BetRepositoryHive().getBets();
    final betsById = {for (var bet in allBets) bet.id: bet};

    final inProgressBets = inProgressBetIds.map((id) => betsById[id]).whereType<Bet>().toList();
    final completedBets = completedBetIds.map((id) => betsById[id]).whereType<Bet>().toList();
    final canceledBets = canceledBetIds.map((id) => betsById[id]).whereType<Bet>().toList();
    final wishlistedBets = wishlistedBetIds.map((id) => betsById[id]).whereType<Bet>().toList();

    return User(
      id: userId,
      imgProfilUrl: imgProfilUrl,
      name: name,
      wallet: wallet,
      inProgressBets: inProgressBets,
      completedBets: completedBets,
      canceledBets: canceledBets,
      wishlistedBets: wishlistedBets,
    );
  }

  @override
  Future<bool> isNameTaken(String name) async {
    final prefs = await SharedPreferences.getInstance();
    final userIdsList = prefs.getStringList(_userIdsListKey) ?? [];
    final nameLower = name.trim().toLowerCase();
    if (nameLower.isEmpty) return false;
    for (final userId in userIdsList) {
      final existingName = prefs.getString('${userId}_name') ?? '';
      if (existingName.trim().toLowerCase() == nameLower) {
        return true;
      }
    }
    return false;
  }

  @override
  Future<User> createUser({
    required String name,
    String? imgProfilUrl,
    int initialTokens = 1000,
  }) async {
    if (await isNameTaken(name)) {
      throw Exception('Ce pseudo est déjà utilisé');
    }
    // Générer un ID unique
    final userId = _uuid.v4();
    
    final newUser = User(
      id: userId,
      imgProfilUrl: imgProfilUrl ?? '😀',
      name: name,
      wallet: Wallet(id: userId, tokens: initialTokens),
      inProgressBets: [],
      completedBets: [],
      canceledBets: [],
      wishlistedBets: [],
    );
    
    await saveUser(newUser);
    
    // Ajouter l'ID à la liste des utilisateurs
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final userIdsList = prefs.getStringList(_userIdsListKey) ?? [];
    if (!userIdsList.contains(userId)) {
      userIdsList.add(userId);
      await prefs.setStringList(_userIdsListKey, userIdsList);
    }
    
    return newUser;
  }

  @override
  Future<void> saveUser(User user) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    
    // Sauvegarder avec préfixe userId pour supporter plusieurs utilisateurs
    prefs.setString('${user.id}_imgProfilUrl', user.imgProfilUrl);
    prefs.setString('${user.id}_name', user.name);
    prefs.setString('${user.id}_wallet', jsonEncode(user.wallet.toJson()));
    prefs.setStringList('${user.id}_inProgressBets', user.inProgressBets.map((bet) => bet.id).toList());
    prefs.setStringList('${user.id}_completedBets', user.completedBets.map((bet) => bet.id).toList());
    prefs.setStringList('${user.id}_canceledBets', user.canceledBets.map((bet) => bet.id).toList());
    prefs.setStringList('${user.id}_wishlistedBets', user.wishlistedBets.map((bet) => bet.id).toList());
    
    // Définir comme utilisateur actuel
    prefs.setString(_currentUserIdKey, user.id);
  }

  @override
  Future<void> clearCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserIdKey);
  }

  @override
  Future<void> addTokensToUser(String userId, int tokens) async {
    final user = await getUserById(userId);
    final newWallet = Wallet(id: user.wallet.id, tokens: user.wallet.tokens + tokens);
    final updatedUser = user.copyWith(wallet: newWallet);
    await saveUser(updatedUser);
  }
}
