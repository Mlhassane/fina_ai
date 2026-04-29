import 'package:flutter/material.dart';
import 'package:iconly/iconly.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_colors.dart';
import '../models/category.dart';
import '../models/user_preference.dart';
import '../services/isar_service.dart';
import '../services/smart_parser_service.dart';
import 'dashboard_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  final TextEditingController _nameController = TextEditingController();
  final IsarService db = IsarService();
  
  int _currentPage = 0;
  final int _totalPages = 3;

  final List<Map<String, dynamic>> _categories = [
    {"name": "Shopping", "icons": ["🥑", "🛒", "🛍️", "🍎"], "selectedIconIndex": 0},
    {"name": "Clothes", "icons": ["👖", "👕", "👗", "👟"], "selectedIconIndex": 0},
    {"name": "Eating", "icons": ["🍔", "🍕", "🌮", "🍣"], "selectedIconIndex": 0},
    {"name": "Luxury", "icons": ["💎", "⌚", "💍", "🍾"], "selectedIconIndex": 0},
    {"name": "Car", "icons": ["🚗", "🏎️", "🏍️", "⛽"], "selectedIconIndex": 0},
    {"name": "Pets", "icons": ["🐶", "🐱", "🐹", "🐰"], "selectedIconIndex": 0},
  ];

  final Set<int> _selectedIndices = {};
  int? _activeCategoryIndex;

  void _onNext() {
    if (_currentPage == 1 && _nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please enter your name")));
      return;
    }
    if (_currentPage == 2 && _selectedIndices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please select at least one category")));
      return;
    }

    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(duration: const Duration(milliseconds: 600), curve: Curves.easeInOut);
    } else {
      _complete();
    }
  }

  void _complete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', _nameController.text);
    await prefs.setBool('show_onboarding', false);

    // Save user preferences to Isar so it's shared with Settings/Dashboard
    final userPrefs = await db.getUserPrefs() ?? UserPreference();
    userPrefs.userName = _nameController.text;
    if (userPrefs.userEmail!.isEmpty) userPrefs.userEmail = "hello@fina.app";
    await db.saveUserPrefs(userPrefs);

    final colors = [
      0xFFFFDAB9, // Peach
      0xFFB0E2FF, // Sky Blue
      0xFFFFC1CC, // Pink
      0xFFFFFACD, // Lemon
      0xFFD1FFB0, // Mint
    ];

    for (int i = 0; i < _selectedIndices.length; i++) {
      int index = _selectedIndices.toList()[i];
      final catData = _categories[index];
      final cat = CategoryItem()
        ..name = catData['name']!
        ..iconIdentifier = catData['icons'][catData['selectedIconIndex']]
        ..colorValue = colors[i % colors.length]
        ..budgetLimit = 200.0 + (i * 50); // Variety in limits
      await db.saveCategory(cat);
    }

    if (mounted) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const DashboardScreen()));
    }
  }

  void _showAddCategoryDialog() {
    String catName = '';
    List<String> suggestedIcons = SmartParserService.getSuggestionsForCategory('');
    int selectedIconIdx = 0;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text("Nouvelle Catégorie"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  onChanged: (value) {
                    setDialogState(() {
                      catName = value;
                      suggestedIcons = SmartParserService.getSuggestionsForCategory(value);
                      selectedIconIdx = 0;
                    });
                  },
                  decoration: const InputDecoration(hintText: "Nom (ex: Amour, Famille)"),
                ),
                const SizedBox(height: 20),
                const Text("Choisir l'icône :", style: TextStyle(fontSize: 12)),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(suggestedIcons.length, (i) {
                    final isSel = selectedIconIdx == i;
                    return GestureDetector(
                      onTap: () => setDialogState(() => selectedIconIdx = i),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSel ? AppColors.accent.withValues(alpha: 0.1) : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: isSel ? Border.all(color: AppColors.accent) : null,
                        ),
                        child: Text(suggestedIcons[i], style: const TextStyle(fontSize: 24)),
                      ),
                    );
                  }),
                )
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Annuler")),
              ElevatedButton(
                onPressed: () {
                  if (catName.isNotEmpty) {
                    setState(() {
                      _categories.add({
                        "name": catName,
                        "icons": suggestedIcons,
                        "selectedIconIndex": selectedIconIdx,
                      });
                      _selectedIndices.add(_categories.length - 1);
                      _activeCategoryIndex = _categories.length - 1;
                    });
                    Navigator.pop(context);
                  }
                },
                child: const Text("Ajouter"),
              )
            ],
          );
        }
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: _currentPage > 0 
          ? IconButton(
              icon: Icon(IconlyLight.arrow_left_2, color: isDark ? Colors.white : Colors.black),
              onPressed: () => _pageController.previousPage(duration: const Duration(milliseconds: 400), curve: Curves.ease),
            )
          : null,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 500, // Minimal height for page content
                        child: PageView(
                          controller: _pageController,
                          physics: const NeverScrollableScrollPhysics(),
                          onPageChanged: (i) => setState(() => _currentPage = i),
                          children: [
                            _buildWelcomePage(isDark),
                            _buildNamePage(isDark),
                            _buildEnhancedCategorySelectionPage(isDark),
                          ],
                        ),
                      ),
                    ),
                    _buildBottomNavigation(isDark),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          );
        }
      ),
    );
  }

  Widget _buildWelcomePage(bool isDark) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(seconds: 1),
      builder: (context, value, child) => Opacity(opacity: value, child: child),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          children: [
            const SizedBox(height: 40),
            Text("Bienvenue sur\nFina", textAlign: TextAlign.center, style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 32)),
            const SizedBox(height: 60),
            Container(height: 240, width: 200, decoration: BoxDecoration(color: isDark ? AppColors.surfaceDark : Colors.white, borderRadius: BorderRadius.circular(40), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 10))]), child: const Icon(IconlyBold.wallet, size: 80, color: AppColors.accent)),
          ],
        ),
      ),
    );
  }

  Widget _buildNamePage(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Column(
        children: [
          const SizedBox(height: 40),
          Text("Comment devons-nous\nvous appeler ?", textAlign: TextAlign.center, style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 28)),
          const SizedBox(height: 80),
          TextField(controller: _nameController, textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold), decoration: InputDecoration(hintText: "Votre Prénom", hintStyle: TextStyle(color: isDark ? Colors.white24 : Colors.black26), border: InputBorder.none)),
          const SizedBox(height: 10),
          AnimatedContainer(duration: const Duration(milliseconds: 500), height: 2, width: _nameController.text.isNotEmpty ? 200 : 100, color: AppColors.accent),
        ],
      ),
    );
  }

  Widget _buildEnhancedCategorySelectionPage(bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          Text("Choisissez vos\ncatégories", style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 32)),
          const SizedBox(height: 30),
          Expanded(
            child: GridView.builder(
              itemCount: _categories.length + 1,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 16, crossAxisSpacing: 16, childAspectRatio: 0.8),
              itemBuilder: (context, index) {
                if (index == _categories.length) return _buildAddCategoryCard(isDark);
                final cat = _categories[index];
                final isSelected = _selectedIndices.contains(index);
                final isActive = _activeCategoryIndex == index;
                return GestureDetector(
                  onTap: () => setState(() {
                    if (isSelected) {
                      if (isActive) { _activeCategoryIndex = null; _selectedIndices.remove(index); } else { _activeCategoryIndex = index; }
                    } else { _selectedIndices.add(index); _activeCategoryIndex = index; }
                  }),
                  child: Column(
                    children: [
                      AnimatedScale(scale: isSelected ? 1.05 : 1.0, duration: const Duration(milliseconds: 200), child: AnimatedContainer(duration: const Duration(milliseconds: 300), height: 90, width: double.infinity, decoration: BoxDecoration(color: isSelected ? AppColors.accent.withValues(alpha: 0.1) : (isDark ? AppColors.surfaceDark : const Color(0xFFF1F5F9)), borderRadius: BorderRadius.circular(20), border: isSelected ? Border.all(color: AppColors.accent, width: 2) : Border.all(color: Colors.transparent, width: 2), boxShadow: isSelected ? [BoxShadow(color: AppColors.accent.withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, 4))] : null), alignment: Alignment.center, child: AnimatedSwitcher(duration: const Duration(milliseconds: 300), child: Text(cat['icons'][cat['selectedIconIndex']], key: ValueKey(cat['selectedIconIndex']), style: const TextStyle(fontSize: 32))))),
                      const SizedBox(height: 8),
                      Text(cat['name']!, style: TextStyle(color: isDark ? Colors.white : Colors.black, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, fontSize: 13)),
                    ],
                  ),
                );
              },
            ),
          ),
          if (_activeCategoryIndex != null) _buildIconSelector(_activeCategoryIndex!, isDark),
        ],
      ),
    );
  }

  Widget _buildAddCategoryCard(bool isDark) {
    return GestureDetector(
      onTap: _showAddCategoryDialog,
      child: Column(
        children: [
          Container(
            height: 90, width: double.infinity,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: isDark ? Colors.white24 : Colors.black12, width: 2)),
            child: Icon(Icons.add, color: isDark ? Colors.white38 : Colors.black38, size: 32),
          ),
          const SizedBox(height: 8),
          Text("Ajouter", style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildIconSelector(int index, bool isDark) {
    final cat = _categories[index];
    final icons = cat['icons'] as List<String>;
    return Container(
      margin: const EdgeInsets.only(bottom: 20), padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      decoration: BoxDecoration(color: isDark ? AppColors.surfaceDark : Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 15, offset: const Offset(0, -5))]),
      child: Column(
        mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Personnaliser ${cat['name']}", style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: List.generate(icons.length, (idx) {
            final isSel = cat['selectedIconIndex'] == idx;
            return GestureDetector(onTap: () => setState(() => cat['selectedIconIndex'] = idx), child: AnimatedContainer(duration: const Duration(milliseconds: 200), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: isSel ? AppColors.accent.withValues(alpha: 0.1) : Colors.transparent, borderRadius: BorderRadius.circular(12), border: isSel ? Border.all(color: AppColors.accent) : null), child: Text(icons[idx], style: const TextStyle(fontSize: 24))));
          })),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation(bool isDark) {
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(height: 84, width: 84, child: CircularProgressIndicator(value: (_currentPage + 1) / _totalPages, strokeWidth: 3, backgroundColor: isDark ? Colors.white10 : Colors.black12, valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent))),
        GestureDetector(onTap: _onNext, child: Container(height: 64, width: 64, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle), child: AnimatedSwitcher(duration: const Duration(milliseconds: 300), child: Icon(_currentPage == _totalPages - 1 ? Icons.check : IconlyLight.arrow_right_2, key: ValueKey(_currentPage), color: Colors.white)))),
      ],
    );
  }
}
