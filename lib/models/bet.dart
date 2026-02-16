import 'package:esme2526/models/data_bet.dart';

class Bet {
  final String id;
  final String title;
  final String description;
  final double odds;
  final DateTime startTime;
  final DateTime endTime;
  final DataBet dataBet;
  /// Première réponse possible (ex. "Oui") avec sa cote.
  final String? option1Label;
  final double? option1Odds;
  /// Deuxième réponse possible (ex. "Non") avec sa cote.
  final String? option2Label;
  final double? option2Odds;

  Bet({
    required this.id,
    required this.title,
    required this.description,
    required this.odds,
    required this.startTime,
    required this.endTime,
    required this.dataBet,
    this.option1Label,
    this.option1Odds,
    this.option2Label,
    this.option2Odds,
  });

  String get displayOption1Label => option1Label ?? 'Oui';
  double get displayOption1Odds => option1Odds ?? odds;
  String get displayOption2Label => option2Label ?? 'Non';
  double get displayOption2Odds => option2Odds ?? 2.0;
}
