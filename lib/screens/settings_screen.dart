import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconly/iconly.dart';
import '../models/account.dart';
import '../models/category.dart';
import '../models/user_preference.dart';
import '../providers/isar_providers.dart';
import '../theme/app_colors.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    

    final prefsAsync = ref.watch(userPrefsProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : const Color(0xFFFBFBFB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Paramètres", style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 28)),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.black26, size: 28),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 8),
        ],
        automaticallyImplyLeading: false,
      ),
      body: prefsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text("Error: $err")),
        data: (prefs) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle("Utilisateur"),
              const SizedBox(height: 16),
              _buildSettingsTile(
                IconlyBold.profile, 
                prefs?.userName ?? "S'identifier", 
                "Gérer votre compte et vos données", 
                () => _showEditProfileDialog(prefs),
                true
              ),
              _buildSettingsTile(
                IconlyBold.category, 
                "Éditer catégories", 
                "Personnaliser vos catégories de dépenses", 
                _showAddCategoryDialog,
                false
              ),
              _buildSettingsTile(
                IconlyBold.wallet, 
                "Portefeuilles", 
                "Gérer vos comptes et soldes", 
                _showAddAccountDialog,
                false
              ),
              _buildSettingsTile(
                IconlyBold.document, 
                "Exporter en CSV", 
                "Télécharger vos rapports financiers", 
                () {},
                false
              ),
              const SizedBox(height: 32),
              _buildSectionTitle("Application"),
              const SizedBox(height: 16),
              _buildSettingsTile(IconlyBold.notification, "Notifications", "Alertes de budget et rappels", () {}, false),
              _buildSettingsTile(IconlyBold.lock, "Sécurité", "FaceID et code PIN", () {}, false),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Colors.black26));
  }

  Widget _buildSettingsTile(IconData icon, String title, String sub, VoidCallback onTap, bool isPrimary) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        child: Row(
          children: [
            Container(
              height: 56, width: 56,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.03),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, color: Colors.black45, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Colors.black87)),
                  const SizedBox(height: 2),
                  Text(sub, style: const TextStyle(color: Colors.black26, fontSize: 13, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditProfileDialog(UserPreference? prefs) {
    if (prefs == null) return;
    final nameController = TextEditingController(text: prefs.userName);
    final emailController = TextEditingController(text: prefs.userEmail);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        title: const Text("Éditer le profil", style: TextStyle(fontWeight: FontWeight.w900)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: "Nom")),
            TextField(controller: emailController, decoration: const InputDecoration(labelText: "Email")),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isNotEmpty) {
                prefs.userName = nameController.text;
                prefs.userEmail = emailController.text;
                await ref.read(isarServiceProvider).saveUserPrefs(prefs);
                ref.invalidate(userPrefsProvider);
                HapticFeedback.mediumImpact();
                if (!context.mounted) return;
                Navigator.of(context).pop();
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
            child: const Text("Enregistrer", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showAddAccountDialog() {
    final nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        title: const Text("Nouveau Portefeuille", style: TextStyle(fontWeight: FontWeight.w900)),
        content: TextField(controller: nameController, decoration: const InputDecoration(hintText: "Nom du portefeuille")),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isNotEmpty) {
                final acc = AccountItem()..name = nameController.text..balance = 0..colorValue = 0xFFFFDAB9;
                await ref.read(isarServiceProvider).saveAccount(acc);
                ref.invalidate(accountProvider);
                HapticFeedback.mediumImpact();
                if (!context.mounted) return;
                Navigator.of(context).pop();
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
            child: const Text("Créer", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showAddCategoryDialog() {
    final nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        title: const Text("Nouvelle Catégorie", style: TextStyle(fontWeight: FontWeight.w900)),
        content: TextField(controller: nameController, decoration: const InputDecoration(hintText: "Nom de la catégorie")),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isNotEmpty) {
                final cat = CategoryItem()..name = nameController.text..iconIdentifier = "📁"..colorValue = 0xFFFFDAB9..budgetLimit = 200;
                await ref.read(isarServiceProvider).saveCategory(cat);
                ref.invalidate(categoryStreamProvider);
                HapticFeedback.mediumImpact();
                if (!context.mounted) return;
                Navigator.of(context).pop();
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
            child: const Text("Créer", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

