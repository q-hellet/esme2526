import 'package:esme2526/datas/user_bet_repository_hive.dart';
import 'package:esme2526/models/user_bet.dart';

class UserBetCase {
  Future<void> createUserBet(UserBet userBet) async {
    final List<UserBet> userBets =
        await UserBetRepositoryHive().getUserBetsByUserId(userBet.userId);

    if (userBets.isNotEmpty) {
      final isUserBetAlreadyExists = userBets.map((e) => e.id).contains(userBet.id);
      if (isUserBetAlreadyExists) {
        // update user bet (skip duplicate)
        return;
      }
    }

    await UserBetRepositoryHive().saveUserBet(userBet);
  }
}
