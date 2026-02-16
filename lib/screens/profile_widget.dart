import 'package:esme2526/datas/user_repository_interface.dart';
import 'package:esme2526/domain/card_auth_use_case.dart';
import 'package:esme2526/models/user.dart';
import 'package:esme2526/screens/login_page.dart';
import 'package:esme2526/screens/show_my_qr_page.dart';
import 'package:flutter/material.dart';

class ProfileWidget extends StatefulWidget {
  final User user;
  final VoidCallback? onProfileSaved;

  const ProfileWidget({super.key, required this.user, this.onProfileSaved});

  @override
  State<ProfileWidget> createState() => _ProfileWidgetState();
}

/// Emojis proposés pour la photo de profil (cliquer sur l'avatar pour choisir).
const List<String> _profileEmojis = [
  '😀', '😎', '🥳', '😊', '🤩', '😇', '🧑', '👩', '👨', '👧', '👦',
  '🦊', '🐶', '🐱', '🦁', '🐻', '🐼', '🐨', '🦄', '🐸', '🐵',
  '⚽', '🎮', '🎯', '🎸', '🎨', '🔥', '⭐', '❤️', '👍', '🏆',
];

class _ProfileWidgetState extends State<ProfileWidget> {
  late TextEditingController _nameController;
  late String _selectedEmoji;
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _selectedEmoji = _profileEmojis.contains(widget.user.imgProfilUrl)
        ? widget.user.imgProfilUrl
        : _profileEmojis.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ProfileWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.user.id != oldWidget.user.id) return;
    bool changed = false;
    if (widget.user.imgProfilUrl != oldWidget.user.imgProfilUrl) {
      _selectedEmoji = _profileEmojis.contains(widget.user.imgProfilUrl)
          ? widget.user.imgProfilUrl
          : _profileEmojis.first;
      changed = true;
    }
    if (widget.user.name != oldWidget.user.name && _nameController.text != widget.user.name) {
      _nameController.text = widget.user.name;
      changed = true;
    }
    if (changed) setState(() {});
  }

  void _showEmojiPicker() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Choisir une photo de profil',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: _profileEmojis.map((emoji) {
                final selected = emoji == _selectedEmoji;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedEmoji = emoji);
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: selected ? Theme.of(context).colorScheme.primaryContainer : Colors.grey.shade200,
                      shape: BoxShape.circle,
                      border: selected ? Border.all(color: Theme.of(context).colorScheme.primary, width: 3) : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(emoji, style: const TextStyle(fontSize: 32)),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Future<void> _saveUser() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final updatedUser = widget.user.copyWith(
        name: _nameController.text.trim(),
        imgProfilUrl: _selectedEmoji,
      );

      await UserRepositoryInterface.instance.saveUser(updatedUser);

      if (mounted) {
        widget.onProfileSaved?.call();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil enregistré avec succès !')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur lors de l\'enregistrement : $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photo de profil (clic = choisir un emoji)
            Center(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _showEmojiPicker,
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.grey.shade300,
                      child: Text(
                        _selectedEmoji,
                        style: const TextStyle(fontSize: 48),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Appuyez pour changer',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),

            // Pseudo
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Pseudo', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person)),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Veuillez entrer un pseudo';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Jetons (affichage seul, non modifiable)
            ListTile(
              leading: Icon(Icons.token, color: Colors.amber.shade700),
              title: const Text('Jetons'),
              subtitle: Text(
                '${widget.user.wallet.tokens} jetons (non modifiable)',
                style: TextStyle(color: Colors.grey.shade600),
              ),
              dense: true,
            ),
            const SizedBox(height: 24),

            // Afficher mon QR
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final cardId = await CardAuthUseCase().getCardIdForUser(widget.user.id);
                  if (!context.mounted) return;
                  if (cardId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Aucune carte QR associée à ce compte.'),
                        duration: Duration(seconds: 3),
                      ),
                    );
                    return;
                  }
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => ShowMyQrPage(
                        cardId: cardId,
                        isAfterRegistration: false,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.qr_code),
                label: const Text('Afficher mon QR (connexion / validation paris)'),
              ),
            ),
            const SizedBox(height: 16),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isSaving ? null : _saveUser,
                child: _isSaving
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Enregistrer le profil'),
              ),
            ),
            const SizedBox(height: 24),

            // Déconnexion
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Déconnexion'),
                      content: const Text(
                        'Voulez-vous vraiment vous déconnecter ?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: const Text('Annuler'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          style: TextButton.styleFrom(foregroundColor: Colors.red),
                          child: const Text('Déconnexion'),
                        ),
                      ],
                    ),
                  );
                  if (confirm != true || !context.mounted) return;
                  await UserRepositoryInterface.instance.clearCurrentUser();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (context) => const LoginPage()),
                    (route) => false,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Vous êtes déconnecté.')),
                    );
                  }
                },
                icon: const Icon(Icons.logout),
                label: const Text('Déconnexion'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
