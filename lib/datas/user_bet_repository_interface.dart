import 'package:esme2526/models/user_bet.dart';

abstract class UserBetRepositoryInterface {
  Future<void> saveUserBet(UserBet userBet);
  Stream<List<UserBet>> getUserBetsStream();
  Future<List<UserBet>> getUserBets();
  Future<List<UserBet>> getUserBetsByUserId(String userId);
  Stream<List<UserBet>> getUserBetsStreamByUserId(String userId);
}
