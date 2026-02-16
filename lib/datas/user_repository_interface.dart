import 'package:esme2526/datas/user_repository.dart';

import '../models/user.dart';

abstract class UserRepositoryInterface {
  static final UserRepositoryInterface _instance = UserRepository();

  static UserRepositoryInterface get instance => _instance;

  Future<User> getUser();
  Future<User> getUserById(String userId);
  Future<bool> isNameTaken(String name);
  Future<User> createUser({
    required String name,
    String? imgProfilUrl,
    int initialTokens = 1000,
  });
  Future<void> saveUser(User user);
  Future<void> clearCurrentUser();
  Future<void> addTokensToUser(String userId, int tokens);
}
