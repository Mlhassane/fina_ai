import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconly/iconly.dart';
import 'package:intl/intl.dart';
import '../models/category.dart';
import '../providers/isar_providers.dart';
import '../theme/app_colors.dart';
import '../services/groq_service.dart';

class CategoryScreen extends ConsumerStatefulWidget {
  const CategoryScreen({super.key});

  @override
  ConsumerState<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends ConsumerState<CategoryScreen> {
  final List<int> presetColors = [
    0xFFFFDAB9, 0xFFB0E2FF, 0xFFFFC1CC, 0xFFFFFACD,
    0xFFD1FFB0, 0xFFB0FFD1, 0xFFD1B0FF, 0xFFEAD1DC,
    0xFFFFA07A, 0xFF20B2AA, 0xFF9370DB, 0xFFFF69B4,
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final categoriesAsync = ref.watch(categoryStreamProvider);
    final transactionsAsync = ref.watch(transactionStreamProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: isDark ? Colors.white : Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Catégories",
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black,
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.add, color: isDark ? Colors.white : Colors.black),
            onPressed: () => _showAddCategorySheet(isDark),
          ),
        ],
      ),
      body: categoriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Erreur : $err')),
        data: (categories) => transactionsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Erreur : $err')),
          data: (transactions) {
            
            // Calculate spent per category (current month)
            final now = DateTime.now();
            Map<int, double> spentPerCategory = {};
            for (var t in transactions) {
              if (!t.isIncome && t.date.year == now.year && t.date.month == now.month) {
                if (t.category.value != null) {
                  final catId = t.category.value!.id;
                  spentPerCategory[catId] = (spentPerCategory[catId] ?? 0) + t.amount;
                }
              }
            }

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: ListView.builder(
                padding: const EdgeInsets.only(top: 20, bottom: 100),
                itemCount: categories.length,
                itemBuilder: (context, index) {
                  final cat = categories[index];
                  final spent = spentPerCategory[cat.id] ?? 0.0;
                  final limit = cat.budgetLimit ?? 0.0;
                  final progress = limit > 0 ? (spent / limit).clamp(0.0, 1.0) : 0.0;
                  final isOverBudget = spent > limit && limit > 0;

                  return GestureDetector(
                    onTap: () => _showEditBudgetSheet(cat, isDark),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          )
                        ],
                        border: isOverBudget 
                            ? Border.all(color: AppColors.redExpense.withValues(alpha: 0.5), width: 2)
                            : null,
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                height: 50,
                                width: 50,
                                decoration: BoxDecoration(
                                  color: Color(cat.colorValue).withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(cat.iconIdentifier, style: const TextStyle(fontSize: 22)),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cat.name,
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                        color: isDark ? Colors.white : Colors.black,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "${_formatCFA(spent)} / ${_formatCFA(limit)} CFA",
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: isOverBudget ? AppColors.redExpense : (isDark ? Colors.white54 : Colors.black54),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                IconlyLight.arrow_right_2,
                                color: isDark ? Colors.white24 : Colors.black26,
                                size: 20,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: progress,
                              backgroundColor: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                              color: isOverBudget ? AppColors.redExpense : Color(cat.colorValue),
                              minHeight: 8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  String _formatCFA(double amount) {
    return NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0)
        .format(amount)
        .trim();
  }

  // Same edit budget sheet as dashboard but accessible here too
  void _showEditBudgetSheet(CategoryItem cat, bool isDark) {
    final TextEditingController limitController = TextEditingController(
      text: cat.budgetLimit?.toInt().toString() ?? '',
    );
    int selectedColor = cat.colorValue;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
            ),
            padding: const EdgeInsets.fromLTRB(32, 32, 32, 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40, height: 4,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(cat.iconIdentifier, style: const TextStyle(fontSize: 60)),
                const SizedBox(height: 8),
                Text(
                  cat.name,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: presetColors
                        .map((colorVal) => GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setSheetState(() => selectedColor = colorVal);
                              },
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 6),
                                width: 36, height: 36,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(colorVal).withValues(alpha: 0.6),
                                  border: selectedColor == colorVal
                                      ? Border.all(color: AppColors.primary, width: 3)
                                      : null,
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: limitController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  autofocus: true,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                  decoration: InputDecoration(
                    suffixText: " CFA",
                    border: InputBorder.none,
                    hintText: "0",
                    hintStyle: TextStyle(color: Colors.black.withValues(alpha: 0.2)),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final newLimit = double.tryParse(limitController.text.trim());
                      try {
                        await ref.read(isarServiceProvider).updateCategory(
                          cat.copyWith(budgetLimit: newLimit, colorValue: selectedColor),
                        );
                      } catch (_) {
                         cat.budgetLimit = newLimit;
                         cat.colorValue = selectedColor;
                         await ref.read(isarServiceProvider).updateCategory(cat);
                      }
                      if (context.mounted) Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? Colors.white : Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    child: Text(
                      "Mettre à jour",
                      style: TextStyle(
                        color: isDark ? Colors.black : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAddCategorySheet(bool isDark) {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController limitController = TextEditingController();
    int selectedColor = presetColors[0];
    String selectedIcon = '📁';
    List<String> currentIcons = ['📁', '🍕', '🚗', '🛍️', '🏠', '🎮', '💊', '🎓', '✈️'];
    bool isGeneratingEmojis = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
            ),
            padding: const EdgeInsets.fromLTRB(32, 24, 32, 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40, height: 4,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2)),
                ),
                const Text("Nouvelle Catégorie", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                // Icon selector
                GestureDetector(
                  onTap: () {
                    final idx = currentIcons.indexOf(selectedIcon);
                    setSheetState(() => selectedIcon = currentIcons[(idx + 1) % currentIcons.length]);
                  },
                  child: Container(
                    height: 80, width: 80,
                    decoration: BoxDecoration(
                      color: Color(selectedColor).withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: isGeneratingEmojis 
                          ? const CircularProgressIndicator(strokeWidth: 2)
                          : Text(selectedIcon, style: const TextStyle(fontSize: 40)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text("Appuyez pour changer l'icône", style: TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 24),
                
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: nameController,
                        decoration: InputDecoration(
                          labelText: "Nom de la catégorie",
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                         color: AppColors.primary,
                         borderRadius: BorderRadius.circular(16),
                      ),
                      child: IconButton(
                         icon: const Icon(Icons.auto_awesome, color: Colors.white),
                         tooltip: "Suggestions IA",
                         onPressed: () async {
                            if (nameController.text.trim().isEmpty) return;
                            setSheetState(() => isGeneratingEmojis = true);
                            
                            final emojis = await GroqService().suggestEmojis(nameController.text.trim());
                            
                            if (mounted) {
                               setSheetState(() {
                                  isGeneratingEmojis = false;
                                  if (emojis.isNotEmpty) {
                                     currentIcons = emojis;
                                     selectedIcon = currentIcons.first;
                                  }
                               });
                            }
                         },
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: limitController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: "Budget mensuel (Optionnel)",
                    suffixText: "CFA",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
                const SizedBox(height: 24),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: presetColors
                        .map((colorVal) => GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setSheetState(() => selectedColor = colorVal);
                              },
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 6),
                                width: 36, height: 36,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(colorVal).withValues(alpha: 0.6),
                                  border: selectedColor == colorVal
                                      ? Border.all(color: AppColors.primary, width: 3)
                                      : null,
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (nameController.text.trim().isEmpty) return;
                      final cat = CategoryItem()
                        ..name = nameController.text.trim()
                        ..iconIdentifier = selectedIcon
                        ..colorValue = selectedColor
                        ..budgetLimit = double.tryParse(limitController.text.trim());
                      await ref.read(isarServiceProvider).saveCategory(cat);
                      if (context.mounted) Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? Colors.white : Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    child: Text(
                      "Créer",
                      style: TextStyle(
                        color: isDark ? Colors.black : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
