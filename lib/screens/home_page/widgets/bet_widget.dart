import 'package:esme2526/models/bet.dart';
import 'package:esme2526/screens/bet_page.dart';
import 'package:esme2526/datas/bet_repository_hive.dart';
import 'package:flutter/material.dart';

class BetWidget extends StatefulWidget {
  final Bet bet;

  const BetWidget({super.key, required this.bet});

  @override
  State<BetWidget> createState() => _BetWidgetState();
}

class _BetWidgetState extends State<BetWidget> {
  final BetRepositoryHive _betRepository = BetRepositoryHive();

  Future<void> _deleteBet() async {
    // Afficher une confirmation avant de supprimer
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer le pari'),
        content: Text('Êtes-vous sûr de vouloir supprimer "${widget.bet.title}" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _betRepository.deleteBet(widget.bet.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pari supprimé'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        // Clic normal : ouvre la page de détail
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => BetPage(bet: widget.bet, textEditingController: TextEditingController()),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(12.0),
          boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.2), spreadRadius: 1, blurRadius: 5, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon Image Section (Option 4: Icônes Material avec couleurs)
            Flexible(
              child: ClipRRect(
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(12.0), topRight: Radius.circular(12.0)),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: _buildIconImage(widget.bet.title),
                ),
              ),
            ),

            // Content Section
            Flexible(
              child: Padding(
                padding: const EdgeInsets.all(4.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Flexible(
                      child: Text(
                        widget.bet.title,
                        style: const TextStyle(fontSize: 18.0, fontWeight: FontWeight.bold, color: Colors.black87),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    // Description
                    Flexible(
                      child: Text(
                        widget.bet.description,
                        style: const TextStyle(fontSize: 14.0, color: Colors.grey),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A237E), // Bleu nuit
                              borderRadius: BorderRadius.circular(8.0),
                            ),
                            child: Text(
                              'x${widget.bet.odds.toStringAsFixed(2)}',
                              style: const TextStyle(fontSize: 18.0, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          ),
                        ),

                        Flexible(
                          child: FilledButton(
                            onPressed: () {
                              // Alert dialog to place a bet
                              showDialog(
                                context: context,
                                builder: (context) {
                                  return AlertDialog(
                                    title: const Text('Placer le pari'),
                                    content: const Text('Êtes-vous sûr de vouloir placer ce pari ?'),
                                    actions: [
                                      TextButton(
                                        onPressed: () {
                                          Navigator.of(context).pop();
                                        },
                                        child: const Text('Annuler'),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          Navigator.of(context).pop();
                                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pari enregistré !')));
                                        },
                                        child: const Text('Confirmer'),
                                      ),
                                    ],
                                  );
                                },
                              );
                            },
                            child: const Text('Placer le pari'),
                          ),
                        ),

                        // Time indicator
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
                            decoration: BoxDecoration(color: Colors.orange.shade100, borderRadius: BorderRadius.circular(6.0)),
                            child: Text(
                              'Début : ${_formatDateTime(widget.bet.startTime)}',
                              style: TextStyle(fontSize: 12.0, fontWeight: FontWeight.w500, color: Colors.orange.shade800),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Bouton Supprimer en dessous de la zone de placement
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _deleteBet,
                        icon: const Icon(Icons.delete, size: 18),
                        label: const Text('Supprimer'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: const BorderSide(color: Colors.red),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  /// Option 4: Widget pour afficher une icône Material avec couleur basée sur le titre
  Widget _buildIconImage(String title) {
    IconData icon = _getIconFromTitle(title);
    Color color = _getColorFromTitle(title);
    Color colorLight = color.withOpacity(0.3);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, colorLight],
        ),
      ),
      child: Center(
        child: Icon(
          icon,
          size: 80,
          color: Colors.white,
        ),
      ),
    );
  }

  /// Extrait l'icône Material appropriée depuis le titre du pari
  IconData _getIconFromTitle(String title) {
    String lower = title.toLowerCase();

    // ========== NOUVELLES CATÉGORIES (90% des paris) ==========
    
    // JO d'Hiver (10% - 5 paris)
    if (lower.contains('jo d\'hiver') || lower.contains('jo d\'hiver') || lower.contains('olympiques d\'hiver')) {
      if (lower.contains('ski')) return Icons.ac_unit;
      if (lower.contains('patinage')) return Icons.ac_unit;
      if (lower.contains('biathlon')) return Icons.snowshoeing;
      if (lower.contains('snowboard')) return Icons.ac_unit;
      if (lower.contains('saut à ski')) return Icons.ac_unit;
      return Icons.ac_unit; // Par défaut pour JO d'hiver
    }
    
    // Politique (30% - 15 paris)
    if (lower.contains('politique') || lower.contains('élection') || lower.contains('présidentiel') || 
        lower.contains('référendum') || lower.contains('législative') || lower.contains('européenne') ||
        lower.contains('gouvernement') || lower.contains('ministre') || lower.contains('parlement') ||
        lower.contains('sénat') || lower.contains('alliance') || lower.contains('manifestation') ||
        lower.contains('traité') || lower.contains('censure')) {
      return Icons.how_to_vote; // Icône de vote
    }
    
    // Divertissement (30% - 15 paris)
    if (lower.contains('divertissement') || lower.contains('cinéma') || lower.contains('oscar') ||
        lower.contains('musique') || lower.contains('grammy') || lower.contains('télévision') ||
        lower.contains('série') || lower.contains('cannes') || lower.contains('concert') ||
        lower.contains('jeux vidéo') || lower.contains('goty') || lower.contains('festival') ||
        lower.contains('télé-réalité') || lower.contains('comédie') || lower.contains('stand-up') ||
        lower.contains('streaming') || lower.contains('livre') || lower.contains('bestseller') ||
        lower.contains('théâtre') || lower.contains('molière') || lower.contains('influenceur') ||
        lower.contains('podcast') || lower.contains('mode') || lower.contains('fashion')) {
      return Icons.movie; // Icône cinéma/divertissement
    }
    
    // Économie (30% - 15 paris)
    if (lower.contains('économie') || lower.contains('économique') || lower.contains('pib') ||
        lower.contains('inflation') || lower.contains('chômage') || lower.contains('bourse') ||
        lower.contains('cac 40') || lower.contains('cryptomonnaie') || lower.contains('bitcoin') ||
        lower.contains('fusion') || lower.contains('ipo') || lower.contains('bce') ||
        lower.contains('taux') || lower.contains('immobilier') || lower.contains('pétrole') ||
        lower.contains('baril') || lower.contains('entreprise') || lower.contains('chiffre d\'affaires') ||
        lower.contains('revenu') || lower.contains('commerce') || lower.contains('exportation') ||
        lower.contains('startup') || lower.contains('licorne') || lower.contains('consommation') ||
        lower.contains('black friday')) {
      return Icons.trending_up; // Icône économie/croissance
    }

    // ========== ANCIENS SPORTS (gardés pour compatibilité) ==========
    // Sports principaux avec leurs variantes
    if (lower.contains('football') && !lower.contains('américain')) {
      return Icons.sports_soccer;
    }
    if (lower.contains('soccer')) {
      return Icons.sports_soccer;
    }
    if (lower.contains('tennis') && !lower.contains('table')) {
      return Icons.sports_tennis;
    }
    if (lower.contains('tennis de table') || lower.contains('ping-pong')) {
      return Icons.sports_tennis;
    }
    if (lower.contains('basket') || lower.contains('basketball')) {
      return Icons.sports_basketball;
    }
    if (lower.contains('rugby')) {
      return Icons.sports_rugby;
    }
    if (lower.contains('hockey')) {
      return Icons.sports_hockey;
    }
    if (lower.contains('baseball')) {
      return Icons.sports_baseball;
    }
    if (lower.contains('golf')) {
      return Icons.sports_golf;
    }
    if (lower.contains('volleyball') || lower.contains('volley')) {
      return Icons.sports_volleyball;
    }
    if (lower.contains('formule 1') || lower.contains('f1') || lower.contains('automobile') || lower.contains('rallye')) {
      return Icons.directions_car;
    }
    if (lower.contains('cyclisme') || lower.contains('vélo') || lower.contains('bike')) {
      return Icons.directions_bike;
    }
    if (lower.contains('natation') || lower.contains('swim')) {
      return Icons.pool;
    }
    if (lower.contains('athlétisme') || lower.contains('sprint') || lower.contains('marathon')) {
      return Icons.directions_run;
    }
    if (lower.contains('boxe') || lower.contains('boxing')) {
      return Icons.sports_mma;
    }
    if (lower.contains('escalade') || lower.contains('climbing')) {
      return Icons.terrain;
    }
    if (lower.contains('ski') || lower.contains('snow')) {
      return Icons.ac_unit;
    }
    if (lower.contains('e-sport') || lower.contains('esport') || lower.contains('gaming') || lower.contains('league of legends') || lower.contains('valorant')) {
      return Icons.videogame_asset;
    }
    if (lower.contains('surf')) {
      return Icons.waves;
    }
    if (lower.contains('badminton')) {
      return Icons.sports_tennis;
    }
    if (lower.contains('handball')) {
      return Icons.sports_handball;
    }
    if (lower.contains('cricket')) {
      return Icons.sports_cricket;
    }
    if (lower.contains('judo') || lower.contains('taekwondo') || lower.contains('lutte')) {
      return Icons.sports_martial_arts;
    }
    if (lower.contains('gymnastique') || lower.contains('gymnastics')) {
      return Icons.sports_gymnastics;
    }
    if (lower.contains('patinage') || lower.contains('skating')) {
      return Icons.ac_unit; // Icône pour le patinage (glace)
    }
    if (lower.contains('biathlon')) {
      return Icons.snowshoeing;
    }
    if (lower.contains('aviron') || lower.contains('rowing')) {
      return Icons.rowing;
    }
    if (lower.contains('canoë') || lower.contains('kayak')) {
      return Icons.kayaking;
    }
    if (lower.contains('water-polo') || lower.contains('water polo')) {
      return Icons.water;
    }
    if (lower.contains('haltérophilie') || lower.contains('weightlifting')) {
      return Icons.fitness_center;
    }
    if (lower.contains('tir') || lower.contains('arc') || lower.contains('shooting')) {
      return Icons.gps_fixed; // Icône pour le tir à l'arc (cible)
    }

    // Par défaut : icône sport générique
    return Icons.sports;
  }

  /// Extrait la couleur appropriée depuis le titre du pari
  Color _getColorFromTitle(String title) {
    String lower = title.toLowerCase();

    // ========== NOUVELLES CATÉGORIES (90% des paris) ==========
    
    // JO d'Hiver (10% - 5 paris) - Bleu/Blanc pour l'hiver
    if (lower.contains('jo d\'hiver') || lower.contains('jo d\'hiver') || lower.contains('olympiques d\'hiver')) {
      return Colors.blue.shade300; // Couleur hivernale
    }
    
    // Politique (30% - 15 paris) - Bleu pour la politique
    if (lower.contains('politique') || lower.contains('élection') || lower.contains('présidentiel') || 
        lower.contains('référendum') || lower.contains('législative') || lower.contains('européenne') ||
        lower.contains('gouvernement') || lower.contains('ministre') || lower.contains('parlement') ||
        lower.contains('sénat') || lower.contains('alliance') || lower.contains('manifestation') ||
        lower.contains('traité') || lower.contains('censure')) {
      return Colors.blue.shade800; // Bleu politique
    }
    
    // Divertissement (30% - 15 paris) - Bleu nuit / indigo
    if (lower.contains('divertissement') || lower.contains('cinéma') || lower.contains('oscar') ||
        lower.contains('musique') || lower.contains('grammy') || lower.contains('télévision') ||
        lower.contains('série') || lower.contains('cannes') || lower.contains('concert') ||
        lower.contains('jeux vidéo') || lower.contains('goty') || lower.contains('festival') ||
        lower.contains('télé-réalité') || lower.contains('comédie') || lower.contains('stand-up') ||
        lower.contains('streaming') || lower.contains('livre') || lower.contains('bestseller') ||
        lower.contains('théâtre') || lower.contains('molière') || lower.contains('influenceur') ||
        lower.contains('podcast') || lower.contains('mode') || lower.contains('fashion')) {
      return Colors.indigo.shade700; // Bleu nuit divertissement
    }
    
    // Économie (30% - 15 paris) - Vert/Or pour l'économie
    if (lower.contains('économie') || lower.contains('économique') || lower.contains('pib') ||
        lower.contains('inflation') || lower.contains('chômage') || lower.contains('bourse') ||
        lower.contains('cac 40') || lower.contains('cryptomonnaie') || lower.contains('bitcoin') ||
        lower.contains('fusion') || lower.contains('ipo') || lower.contains('bce') ||
        lower.contains('taux') || lower.contains('immobilier') || lower.contains('pétrole') ||
        lower.contains('baril') || lower.contains('entreprise') || lower.contains('chiffre d\'affaires') ||
        lower.contains('revenu') || lower.contains('commerce') || lower.contains('exportation') ||
        lower.contains('startup') || lower.contains('licorne') || lower.contains('consommation') ||
        lower.contains('black friday')) {
      return Colors.green.shade700; // Vert économie
    }

    // ========== ANCIENS SPORTS (gardés pour compatibilité) ==========
    // Sports avec leurs couleurs associées
    if (lower.contains('football') && !lower.contains('américain')) {
      return Colors.green.shade700;
    }
    if (lower.contains('soccer')) {
      return Colors.green.shade700;
    }
    if (lower.contains('tennis') && !lower.contains('table')) {
      return Colors.yellow.shade700;
    }
    if (lower.contains('tennis de table') || lower.contains('ping-pong')) {
      return Colors.orange.shade700;
    }
    if (lower.contains('basket') || lower.contains('basketball')) {
      return Colors.orange.shade700;
    }
    if (lower.contains('rugby')) {
      return Colors.red.shade700;
    }
    if (lower.contains('hockey')) {
      return Colors.blue.shade700;
    }
    if (lower.contains('baseball')) {
      return Colors.brown.shade700;
    }
    if (lower.contains('golf')) {
      return Colors.green.shade600;
    }
    if (lower.contains('volleyball') || lower.contains('volley')) {
      return Colors.indigo.shade700;
    }
    if (lower.contains('formule 1') || lower.contains('f1') || lower.contains('automobile') || lower.contains('rallye')) {
      return Colors.red.shade800;
    }
    if (lower.contains('cyclisme') || lower.contains('vélo') || lower.contains('bike')) {
      return Colors.yellow.shade800;
    }
    if (lower.contains('natation') || lower.contains('swim')) {
      return Colors.blue.shade600;
    }
    if (lower.contains('athlétisme') || lower.contains('sprint') || lower.contains('marathon')) {
      return Colors.orange.shade600;
    }
    if (lower.contains('boxe') || lower.contains('boxing')) {
      return Colors.red.shade900;
    }
    if (lower.contains('escalade') || lower.contains('climbing')) {
      return Colors.brown.shade600;
    }
    if (lower.contains('ski') || lower.contains('snow')) {
      return Colors.blue.shade300;
    }
    if (lower.contains('e-sport') || lower.contains('esport') || lower.contains('gaming') || lower.contains('league of legends') || lower.contains('valorant')) {
      return Colors.indigo.shade800;
    }
    if (lower.contains('surf')) {
      return Colors.cyan.shade700;
    }
    if (lower.contains('badminton')) {
      return Colors.teal.shade700;
    }
    if (lower.contains('handball')) {
      return Colors.pink.shade700;
    }
    if (lower.contains('cricket')) {
      return Colors.green.shade800;
    }
    if (lower.contains('judo') || lower.contains('taekwondo') || lower.contains('lutte')) {
      return Colors.indigo.shade700;
    }
    if (lower.contains('gymnastique') || lower.contains('gymnastics')) {
      return Colors.pink.shade600;
    }
    if (lower.contains('patinage') || lower.contains('skating')) {
      return Colors.blue.shade400;
    }
    if (lower.contains('biathlon')) {
      return Colors.grey.shade700;
    }
    if (lower.contains('aviron') || lower.contains('rowing')) {
      return Colors.blue.shade800;
    }
    if (lower.contains('canoë') || lower.contains('kayak')) {
      return Colors.cyan.shade600;
    }
    if (lower.contains('water-polo') || lower.contains('water polo')) {
      return Colors.lightBlue.shade700;
    }
    if (lower.contains('haltérophilie') || lower.contains('weightlifting')) {
      return Colors.deepOrange.shade700;
    }
    if (lower.contains('tir') || lower.contains('arc') || lower.contains('shooting')) {
      return Colors.amber.shade800;
    }

    // Par défaut : couleur bleue générique
    return Colors.blue.shade700;
  }
}
