import 'package:esme2526/datas/user_repository_interface.dart';
import 'package:esme2526/datas/nfc_mapping_repository.dart';
import 'package:esme2526/models/user.dart';
import 'package:uuid/uuid.dart';

/// Use case pour l'authentification par carte (QR code).
class CardAuthUseCase {
  final UserRepositoryInterface _userRepository = UserRepositoryInterface.instance;
  final NfcMappingRepository _mappingRepository = NfcMappingRepository();

  /// Authentifie avec un identifiant de carte (scanné en QR).
  Future<User> authenticateWithCardId(String cardId) async {
    final cardUid = cardId.trim();
    if (cardUid.isEmpty) {
      throw Exception('Identifiant de carte vide');
    }
    try {
      final userAccountId = await _mappingRepository.getUserAccountIdByCardId(cardUid);
      final user = await _userRepository.getUserById(userAccountId);
      await _userRepository.saveUser(user);
      await _mappingRepository.updateLastUsed(cardUid);
      return user;
    } catch (e) {
      if (e.toString().contains('non trouvée') || e.toString().contains('non reconnue')) {
        throw Exception('CARTE_NON_RECONNUE');
      }
      rethrow;
    }
  }

  /// Crée un compte et associe une carte par identifiant (scanné en QR).
  Future<User> registerNewUserWithCardId({
    required String cardId,
    required String name,
    String? imgProfilUrl,
  }) async {
    final cardUid = cardId.trim();
    if (cardUid.isEmpty) {
      throw Exception('Identifiant de carte vide');
    }
    final cardExists = await _mappingRepository.cardExists(cardUid);
    if (cardExists) {
      throw Exception('Cette carte est déjà associée à un compte');
    }
    final user = await _userRepository.createUser(
      name: name,
      imgProfilUrl: imgProfilUrl,
    );
    await _mappingRepository.createMapping(
      cardUserId: cardUid,
      userAccountId: user.id,
    );
    await _userRepository.saveUser(user);
    return user;
  }

  /// Crée un compte avec un QR généré (UUID). Retourne l'utilisateur et l'identifiant carte.
  Future<({User user, String cardId})> registerNewUserWithGeneratedQr({
    required String name,
    String? imgProfilUrl,
  }) async {
    const uuid = Uuid();
    final cardId = uuid.v4();
    final user = await _userRepository.createUser(
      name: name,
      imgProfilUrl: imgProfilUrl,
    );
    await _mappingRepository.createMapping(
      cardUserId: cardId,
      userAccountId: user.id,
    );
    await _userRepository.saveUser(user);
    return (user: user, cardId: cardId);
  }

  /// Récupère l'identifiant de carte (QR) de l'utilisateur, ou null.
  Future<String?> getCardIdForUser(String userId) async {
    return _mappingRepository.getCardIdByUserAccountId(userId);
  }
}
