/// Modèle pour stocker l'association entre une carte (QR) et un utilisateur
class NfcCardMapping {
  final String cardUserId; // ID unique de la carte (contenu du QR)
  final String userAccountId; // ID du compte utilisateur dans le système
  final DateTime createdAt;
  DateTime? lastUsedAt;

  NfcCardMapping({
    required this.cardUserId,
    required this.userAccountId,
    required this.createdAt,
    this.lastUsedAt,
  });

  /// Met à jour la date de dernière utilisation
  void updateLastUsed() {
    lastUsedAt = DateTime.now();
  }

  Map<String, dynamic> toJson() {
    return {
      'cardUserId': cardUserId,
      'userAccountId': userAccountId,
      'createdAt': createdAt.toIso8601String(),
      'lastUsedAt': lastUsedAt?.toIso8601String(),
    };
  }

  factory NfcCardMapping.fromJson(Map<String, dynamic> json) {
    return NfcCardMapping(
      cardUserId: json['cardUserId'] as String,
      userAccountId: json['userAccountId'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastUsedAt: json['lastUsedAt'] != null
          ? DateTime.parse(json['lastUsedAt'] as String)
          : null,
    );
  }
}
