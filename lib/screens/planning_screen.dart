import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconly/iconly.dart';
import '../theme/app_colors.dart';

class PlanningScreen extends StatefulWidget {
  const PlanningScreen({super.key});

  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen> with SingleTickerProviderStateMixin {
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
          "Planification",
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
            Tab(text: "Abonnements"),
            Tab(text: "Objectifs (Tirelires)"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSubscriptionsTab(isDark),
          _buildGoalsTab(isDark),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          HapticFeedback.heavyImpact();
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Ajout bientôt disponible")));
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Planifier", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildSubscriptionsTab(bool isDark) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text("Vos prochaines échéances", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 16),
        _buildSubscriptionCard(
          "Canal+",
          "15 000 CFA",
          "Dans 3 jours",
          Icons.tv,
          Colors.blue,
          isDark,
          isUrgent: true,
        ),
        const SizedBox(height: 16),
        _buildSubscriptionCard(
          "CanalBox (Fibre)",
          "15 000 CFA",
          "Dans 12 jours",
          Icons.wifi,
          Colors.orange,
          isDark,
        ),
        const SizedBox(height: 16),
        _buildSubscriptionCard(
          "Facture Senelec",
          "Variable",
          "Le 25 du mois",
          Icons.bolt,
          AppColors.amberIncome,
          isDark,
        ),
      ],
    );
  }

  Widget _buildGoalsTab(bool isDark) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text("Projets et Épargnes en cours", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 16),
        _buildGoalCard(
          "Voyage à Abidjan",
          "Vacances",
          150000,
          300000,
          Icons.flight_takeoff,
          AppColors.success,
          isDark,
        ),
        const SizedBox(height: 16),
        _buildGoalCard(
          "Nouvel Ordinateur Mac",
          "Outil de travail",
          200000,
          800000,
          Icons.laptop_mac,
          Colors.purple,
          isDark,
        ),
        const SizedBox(height: 16),
        _buildGoalCard(
          "Fonds d'Urgence",
          "Sécurité",
          50000,
          200000,
          Icons.health_and_safety,
          AppColors.accent,
          isDark,
        ),
      ],
    );
  }

  Widget _buildSubscriptionCard(String name, String price, String dueIn, IconData icon, Color color, bool isDark, {bool isUrgent = false}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: isUrgent ? Border.all(color: AppColors.redExpense.withValues(alpha: 0.5), width: 2) : null,
        boxShadow: [
          if (!isUrgent) BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 5))
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
           Row(
             children: [
               Container(
                 padding: const EdgeInsets.all(12),
                 decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
                 child: Icon(icon, color: color, size: 24),
               ),
               const SizedBox(width: 16),
               Column(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                   Text(name, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: isDark ? Colors.white : Colors.black)),
                   const SizedBox(height: 4),
                   Text(price, style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.bold)),
                 ],
               ),
             ],
           ),
           Container(
             padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
             decoration: BoxDecoration(
               color: isUrgent ? AppColors.redExpense.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.05),
               borderRadius: BorderRadius.circular(12),
             ),
             child: Text(
               dueIn,
               style: TextStyle(
                 fontWeight: FontWeight.w900,
                 fontSize: 12,
                 color: isUrgent ? AppColors.redExpense : (isDark ? Colors.white70 : Colors.black54),
               ),
             ),
           ),
        ],
      ),
    );
  }

  Widget _buildGoalCard(String title, String category, int saved, int target, IconData icon, Color color, bool isDark) {
    double progress = saved / target;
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
                    Text(category, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
               Text(
                 "${_formatAmount(saved)} / ${_formatAmount(target)} CFA",
                 style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
               ),
               Text(
                 "${(progress * 100).toInt()}%",
                 style: TextStyle(fontWeight: FontWeight.w900, color: color),
               ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
              color: color,
              minHeight: 12,
            ),
          )
        ],
      ),
    );
  }

  String _formatAmount(int amount) {
    return amount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]} ');
  }
}
