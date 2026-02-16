import 'package:esme2526/models/nfc_card_mapping.dart';
import 'package:hive_ce/hive.dart';

/// Repository pour gérer les associations carte (QR) → utilisateur
class NfcMappingRepository {
  final Future<Box<NfcCardMapping>> _mappingBoxFuture;

  // Singleton instance
  static NfcMappingRepository? _instance;

  // Private constructor
  NfcMappingRepository._internal()
      : _mappingBoxFuture = Hive.openBox<NfcCardMapping>('nfcCardMappings');

  // Factory constructor that returns the singleton instance
  factory NfcMappingRepository() {
    _instance ??= NfcMappingRepository._internal();
    return _instance!;
  }

  // Helper method to get the box, ensuring it's initialized
  Future<Box<NfcCardMapping>> get _mappingBox => _mappingBoxFuture;

  /// Récupère l'ID du compte utilisateur associé à une carte
  /// Lance une exception si la carte n'est pas enregistrée
  Future<String> getUserAccountIdByCardId(String cardUserId) async {
    final box = await _mappingBox;
    try {
      final mapping = box.values.firstWhere(
        (mapping) => mapping.cardUserId == cardUserId,
      );
      return mapping.userAccountId;
    } catch (e) {
      throw Exception('Carte non trouvée');
    }
  }

  /// Récupère l'identifiant de carte (QR) associé à un utilisateur, ou null si aucun.
  Future<String?> getCardIdByUserAccountId(String userAccountId) async {
    final box = await _mappingBox;
    try {
      final mapping = box.values.firstWhere(
        (m) => m.userAccountId == userAccountId,
      );
      return mapping.cardUserId;
    } catch (_) {
      return null;
    }
  }

  /// Vérifie si une carte est déjà associée à un compte
  Future<bool> cardExists(String cardUserId) async {
    final box = await _mappingBox;
    return box.values.any((mapping) => mapping.cardUserId == cardUserId);
  }

  /// Crée une nouvelle association carte NFC → utilisateur
  Future<void> createMapping({
    required String cardUserId,
    required String userAccountId,
  }) async {
    final box = await _mappingBox;

    // Vérifier que la carte n'est pas déjà associée
    if (await cardExists(cardUserId)) {
      throw Exception('Cette carte est déjà associée à un compte');
    }

    // Vérifier que l'utilisateur n'a pas déjà une carte associée
    try {
      final existingMapping = box.values.firstWhere(
        (mapping) => mapping.userAccountId == userAccountId,
      );
      if (existingMapping.cardUserId.isNotEmpty) {
        throw Exception('Cet utilisateur a déjà une carte associée');
      }
    } catch (e) {
      // Pas d'exception si aucun mapping trouvé (c'est normal pour un nouvel utilisateur)
      // firstWhere lance "Bad state: No element" (EN) ou "Aucun élément" (FR)
      final msg = e.toString();
      if (msg.contains('No element') || msg.contains('Aucun élément')) {
        // OK, pas de mapping existant pour cet utilisateur
      } else {
        rethrow;
      }
    }

    final mapping = NfcCardMapping(
      cardUserId: cardUserId,
      userAccountId: userAccountId,
      createdAt: DateTime.now(),
    );

    await box.put(cardUserId, mapping);
  }

  /// Met à jour la date de dernière utilisation d'une carte
  Future<void> updateLastUsed(String cardUserId) async {
    final box = await _mappingBox;
    final mapping = box.get(cardUserId);
    if (mapping != null) {
      final updatedMapping = NfcCardMapping(
        cardUserId: mapping.cardUserId,
        userAccountId: mapping.userAccountId,
        createdAt: mapping.createdAt,
        lastUsedAt: DateTime.now(),
      );
      await box.put(cardUserId, updatedMapping);
    }
  }

  /// Récupère toutes les associations (pour debug/admin)
  Future<List<NfcCardMapping>> getAllMappings() async {
    final box = await _mappingBox;
    return box.values.toList();
  }

  /// Supprime une association (pour déconnexion de carte)
  Future<void> deleteMapping(String cardUserId) async {
    final box = await _mappingBox;
    await box.delete(cardUserId);
  }
}
