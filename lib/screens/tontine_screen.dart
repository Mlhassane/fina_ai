import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconly/iconly.dart';
import '../theme/app_colors.dart';

class TontineScreen extends StatefulWidget {
  const TontineScreen({super.key});

  @override
  State<TontineScreen> createState() => _TontineScreenState();
}

class _TontineScreenState extends State<TontineScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : const Color(0xFFFBFBFB),
      appBar: AppBar(
        title: Text(
          "Tontine & Dettes",
          style: TextStyle(fontWeight: FontWeight.w900, color: isDark ? Colors.white : Colors.black),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: isDark ? Colors.white : Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accent,
          labelColor: AppColors.accent,
          unselectedLabelColor: Colors.grey,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          tabs: const [
            Tab(text: "Tontines"),
            Tab(text: "Prêts & Dettes"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTontinesTab(isDark),
          _buildDebtsTab(isDark),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          HapticFeedback.heavyImpact();
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Ajout bientôt disponible")));
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Nouveau", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildTontinesTab(bool isDark) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        _buildInfoCard(
          "Tontine Famille (Tour \u00E0 Tour)",
          "Mon tour: Décembre",
          "50 000 CFA / mois",
          0.4,
          Icons.groups,
          AppColors.accent,
          isDark,
        ),
        const SizedBox(height: 16),
        _buildInfoCard(
          "Projet Achat Voiture",
          "Moi avec moi-même",
          "100 000 CFA / mois",
          0.75,
          Icons.directions_car,
          AppColors.success,
          isDark,
        ),
      ],
    );
  }

  Widget _buildDebtsTab(bool isDark) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text("À rembourser (Dettes)", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 12),
        _buildDebtCard("Loyers en retard", "Due: 05 Nov", "-25 000 CFA", AppColors.redExpense, isDark),
        const SizedBox(height: 24),
        const Text("On me doit (Prêts)", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 12),
        _buildDebtCard("Mamadou", "Attendu le: 12 Oct", "+15 000 CFA", AppColors.success, isDark),
        const SizedBox(height: 12),
        _buildDebtCard("Transport Samedi", "Attendu le: 20 Oct", "+3 500 CFA", AppColors.success, isDark),
      ],
    );
  }

  Widget _buildInfoCard(String title, String subtitle, String amountInfo, double progress, IconData icon, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 15, offset: const Offset(0, 5))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
               Text("Cotisation:", style: TextStyle(color: isDark ? Colors.white70 : Colors.black54)),
               Text(amountInfo, style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
              color: color,
              minHeight: 8,
            ),
          )
        ],
      ),
    );
  }

  Widget _buildDebtCard(String name, String date, String amount, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
           Column(
             crossAxisAlignment: CrossAxisAlignment.start,
             children: [
               Text(name, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: isDark ? Colors.white : Colors.black)),
               const SizedBox(height: 4),
               Text(date, style: const TextStyle(fontSize: 12, color: Colors.grey)),
             ],
           ),
           Text(amount, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: color)),
        ],
      ),
    );
  }
}
