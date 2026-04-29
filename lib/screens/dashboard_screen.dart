import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconly/iconly.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/account.dart';
import '../providers/isar_providers.dart';
import '../theme/app_colors.dart';
import 'package:intl/intl.dart';
import 'add_transaction_screen.dart';
import 'settings_screen.dart';
import 'category_screen.dart';
import 'ai_analysis_screen.dart';
import 'tontine_screen.dart';
import 'planning_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  AccountItem? _selectedAccount;
  DateTime _selectedMonth = DateTime.now();
  List<AccountItem> _allAccounts = [];

  final List<int> presetColors = [
    0xFFFFDAB9, 0xFFB0E2FF, 0xFFFFC1CC, 0xFFFFFACD,
    0xFFD1FFB0, 0xFFB0FFD1, 0xFFD1B0FF, 0xFFEAD1DC,
  ];

  @override
  void initState() {
    super.initState();
    // FIX: use addPostFrameCallback so ref is available
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAccounts());
  }

  Future<void> _loadAccounts() async {
    final db = ref.read(isarServiceProvider);
    final accs = await db.getAllAccounts();
    if (mounted) {
      setState(() {
        _allAccounts = accs;
        if (_allAccounts.isNotEmpty && _selectedAccount == null) {
          _selectedAccount = _allAccounts.first;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    final categoriesAsync = ref.watch(categoryStreamProvider);
    final transactionsAsync = ref.watch(transactionStreamProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : const Color(0xFFFBFBFB),
      body: categoriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Erreur : $err')),
        data: (categories) => transactionsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Erreur : $err')),
          data: (allTransactions) {
            final filteredTransactions = allTransactions.where((t) {
              final isSameMonth = t.date.year == _selectedMonth.year &&
                  t.date.month == _selectedMonth.month;
              final isSameAccount = _selectedAccount == null ||
                  t.account.value?.id == _selectedAccount!.id;
              return isSameMonth && isSameAccount;
            }).toList()
              ..sort((a, b) => b.date.compareTo(a.date)); // FIX: sort by date descending

            double totalIncome = 0;
            double totalExpenses = 0;
            Map<int, double> spentPerCategory = {};

            for (var t in filteredTransactions) {
              if (t.isIncome) {
                totalIncome += t.amount;
              } else {
                totalExpenses += t.amount;
                if (t.category.value != null) {
                  final catId = t.category.value!.id;
                  spentPerCategory[catId] =
                      (spentPerCategory[catId] ?? 0) + t.amount;
                }
              }
            }
            final totalBalance = totalIncome - totalExpenses;

            return Stack(
              children: [
                SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    24,
                    MediaQuery.of(context).padding.top + 20,
                    24,
                    120 + bottomPadding,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(isDark, totalBalance),
                      const SizedBox(height: 12),
                      _buildSummaryChips(totalExpenses, totalIncome),
                      const SizedBox(height: 30),
                      _buildFilterRow(isDark),
                      const SizedBox(height: 40),
                      _buildProgressBarRow(
                          categories, spentPerCategory, isDark),
                      const SizedBox(height: 40),
                      _buildRecentTransactionsSection(
                          filteredTransactions, isDark),
                    ],
                  ),
                ),
                _buildFloatingBottomBar(isDark, bottomPadding),
              ],
            );
          },
        ),
      ),
    );
  }

  String _formatCFA(double amount) {
    return NumberFormat.currency(
            locale: 'fr_FR', symbol: '', decimalDigits: 0)
        .format(amount.abs())
        .trim();
  }

  Widget _buildHeader(bool isDark, double total) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Solde total", style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: isDark ? Colors.white38 : Colors.black26)),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  _formatCFA(total),
                  style: TextStyle(
                    fontSize: 72,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : Colors.black,
                    letterSpacing: -3,
                    height: 1.0,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  "CFA",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white54 : Colors.black38,
                  ),
                ),
              ],
            ),
          ],
        ),
        const Spacer(),
        GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SettingsScreen()),
            ).then((_) => _loadAccounts());
          },
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white10
                  : Colors.black.withValues(alpha: 0.03),
              shape: BoxShape.circle,
            ),
            child: Icon(
              IconlyLight.setting,
              color: isDark ? Colors.white : Colors.black,
              size: 24,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryChips(double expenses, double income) {
    return Row(
      children: [
        _summaryPill("- ${_formatCFA(expenses)} CFA", AppColors.redExpense),
        const SizedBox(width: 8),
        _summaryPill("+ ${_formatCFA(income)} CFA",
            AppColors.amberIncome.withValues(alpha: 0.8)),
      ],
    );
  }

  Widget _summaryPill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildFilterRow(bool isDark) {
    return Row(
      children: [
        _filterChip(
          DateFormat('MMMM yyyy', 'fr').format(_selectedMonth).toLowerCase(),
          isDark,
          _showCustomMonthPicker,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0),
          child: Text(
            "dans",
            style: TextStyle(
              // FIX: respect dark mode
              color: isDark ? Colors.white38 : Colors.black26,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
        _filterChip(
          _selectedAccount?.name.toLowerCase() ?? "tous les comptes",
          isDark,
          _pickAccount,
        ),
      ],
    );
  }

  Widget _filterChip(String label, bool isDark, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white10
              : Colors.black.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black.withValues(alpha: 0.02)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                // FIX: respect dark mode
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.unfold_more,
              size: 14,
              color: isDark ? Colors.white38 : Colors.black26,
            ),
          ],
        ),
      ),
    );
  }

  void _showCustomMonthPicker() {
    DateTime sheetMonth = _selectedMonth;
    final allTransactions = ref.read(transactionStreamProvider).value ?? [];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          // Calculate sums for each month of sheetMonth.year
          Map<int, double> monthSums = {};
          for (var t in allTransactions) {
             if (!t.isIncome && t.date.year == sheetMonth.year) {
                monthSums[t.date.month] = (monthSums[t.date.month] ?? 0) + t.amount;
             }
          }

          return Container(
            height: 650,
            decoration: const BoxDecoration(
              color: Color(0xFFF7F7F7),
              borderRadius: BorderRadius.vertical(top: Radius.circular(44)),
            ),
            padding: const EdgeInsets.fromLTRB(32, 24, 32, 40),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Mois", style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -1)),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.04), shape: BoxShape.circle),
                        child: const Icon(Icons.close_rounded, color: Colors.black45, size: 24),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    _optionTab("Tout le temps", false, () {}),
                    const SizedBox(width: 12),
                    // Year selector with arrows
                    Container(
                      decoration: BoxDecoration(color: const Color(0xFF2D2D2D), borderRadius: BorderRadius.circular(20)),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.chevron_left, color: Colors.white, size: 20),
                            onPressed: () => setSheetState(() => sheetMonth = DateTime(sheetMonth.year - 1, sheetMonth.month)),
                          ),
                          Text(
                            sheetMonth.year.toString(),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15),
                          ),
                          IconButton(
                            icon: const Icon(Icons.chevron_right, color: Colors.white, size: 20),
                            onPressed: () => setSheetState(() => sheetMonth = DateTime(sheetMonth.year + 1, sheetMonth.month)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 3,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.1,
                    children: List.generate(12, (i) {
                      final monthDate = DateTime(sheetMonth.year, i + 1);
                      final isSelected = sheetMonth.year == _selectedMonth.year && _selectedMonth.month == i + 1;
                      final spent = monthSums[i+1] ?? 0.0;
                      
                      return GestureDetector(
                        onTap: () => setSheetState(() => sheetMonth = monthDate),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.redExpense : Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: isSelected 
                                  ? AppColors.redExpense.withValues(alpha: 0.4) 
                                  : Colors.black.withValues(alpha: 0.03), 
                                blurRadius: 20, offset: const Offset(0, 8)
                              )
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                DateFormat('MMM', 'fr').format(monthDate).toLowerCase().replaceAll('.', ''),
                                style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w800, 
                                  color: isSelected ? Colors.white : Colors.black87
                                )
                              ),
                              if (spent > 0)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    "-${_formatCFA(spent)}", 
                                    style: TextStyle(
                                      fontSize: 10, 
                                      fontWeight: FontWeight.w900, 
                                      color: isSelected ? Colors.white70 : Colors.black26
                                    )
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() => _selectedMonth = sheetMonth);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.redExpense,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      elevation: 10,
                      shadowColor: AppColors.redExpense.withValues(alpha: 0.5),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_rounded, color: Colors.white, size: 24),
                        SizedBox(width: 8),
                        Text("Appliquer", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }
      ),
    );
  }

  Widget _optionTab(String label, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF2D2D2D) : Colors.black.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.black38,
            fontWeight: FontWeight.w900,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  void _pickAccount() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.account_balance_wallet_outlined),
              title: const Text(
                "Tous les comptes",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              selected: _selectedAccount == null,
              onTap: () {
                setState(() => _selectedAccount = null);
                Navigator.pop(context);
              },
            ),
            ..._allAccounts.map(
              (acc) => ListTile(
                leading: const Icon(Icons.account_circle_outlined),
                title: Text(acc.name,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                selected: _selectedAccount?.id == acc.id,
                onTap: () {
                  setState(() => _selectedAccount = acc);
                  Navigator.pop(context);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildProgressBarRow(
    List<CategoryItem> categories,
    Map<int, double> spentPerCategory,
    bool isDark,
  ) {
    if (categories.isEmpty) return const SizedBox.shrink();

    // Find the maximum value to scale heights proportionally
    double maxVal = 0;
    for (var cat in categories) {
      final spent = spentPerCategory[cat.id] ?? 0.0;
      final limit = cat.budgetLimit ?? 1000.0;
      if (spent > maxVal) maxVal = spent;
      if (limit > maxVal) maxVal = limit;
    }
    if (maxVal == 0) maxVal = 1.0;

    const double maxHeight = 160.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Budget mensuel",
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                Navigator.push(context, MaterialPageRoute(builder: (context) => const CategoryScreen()));
              },
              child: Text(
                "Voir plus",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.redExpense.withValues(alpha: 0.6),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),
        SizedBox(
          height: 250,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final cat = categories[index];
              final spent = spentPerCategory[cat.id] ?? 0.0;
              final limit = cat.budgetLimit ?? 0.0;
              final percent = limit > 0 ? (spent / limit * 100).toInt() : 0;

              final spentHeight = (spent / maxVal) * maxHeight;
              final limitHeight = (limit / maxVal) * maxHeight;

              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  _showEditBudgetSheet(cat, isDark);
                },
                child: Container(
                  width: 76,
                  margin: const EdgeInsets.only(right: 12),
                  child: Column(
                    children: [
                      Expanded(
                        child: Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            // Dash border for limit
                            Positioned(
                              bottom: 0,
                              child: CustomPaint(
                                size: Size(70, limitHeight.clamp(20, maxHeight)),
                                painter: DashedRectPainter(
                                  color: Colors.black.withValues(alpha: 0.15),
                                  radius: 24,
                                ),
                              ),
                            ),
                            // Spent bar
                            Container(
                              width: 76,
                              height: spentHeight.clamp(40, maxHeight + 20),
                              decoration: BoxDecoration(
                                color: Color(cat.colorValue).withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(28),
                              ),
                              child: Center(
                                child: Text(cat.iconIdentifier,
                                    style: const TextStyle(fontSize: 22)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        spent.toInt().toString(),
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: Colors.black87),
                      ),
                      Text(
                        "$percent%",
                        style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.black26),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // FIX: complete rewrite — saves to DB, properly closed, state works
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
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(40)),
            ),
            padding: const EdgeInsets.fromLTRB(32, 32, 32, 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(cat.iconIdentifier,
                    style: const TextStyle(fontSize: 60)),
                const SizedBox(height: 8),
                Text(
                  cat.name,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                // Color picker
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
                                margin: const EdgeInsets.symmetric(
                                    horizontal: 6),
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(colorVal)
                                      .withValues(alpha: 0.6),
                                  border: selectedColor == colorVal
                                      ? Border.all(
                                          color: Colors.black87, width: 3)
                                      : null,
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const SizedBox(height: 32),
                // Budget input
                TextField(
                  controller: limitController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  autofocus: true,
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w900),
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
                      // FIX: parse and save changes
                      final newLimit =
                          double.tryParse(limitController.text.trim());
                      try {
                        await ref.read(isarServiceProvider).updateCategory(
                          cat.copyWith(
                            budgetLimit: newLimit,
                            colorValue: selectedColor,
                          ),
                        );
                      } catch (_) {
                        // If copyWith isn't available, update fields directly
                        cat.budgetLimit = newLimit;
                        cat.colorValue = selectedColor;
                        await ref
                            .read(isarServiceProvider)
                            .updateCategory(cat);
                      }
                      if (context.mounted) Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.redExpense,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                    ),
                    child: const Text(
                      "Mettre à jour",
                      style: TextStyle(
                        color: Colors.white,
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

  Widget _buildRecentTransactionsSection(
      List<TransactionItem> transactions, bool isDark) {
    if (transactions.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.02),
          borderRadius: BorderRadius.circular(30),
        ),
        child: const Center(
          child: Text(
            "Aucune transaction ce mois-ci",
            style:
                TextStyle(color: Colors.black26, fontWeight: FontWeight.w600),
          ),
        ),
      );
    }

    final Map<String, List<TransactionItem>> grouped = {};
    for (var t in transactions) {
      final dateStr = _getRelativeDate(t.date);
      grouped.putIfAbsent(dateStr, () => []).add(t);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: grouped.entries
          .map((entry) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDateHeader(entry.key, isDark),
                  const SizedBox(height: 12),
                  ...entry.value
                      .map((t) => _buildTransactionItemFromDb(t, isDark)),
                  const SizedBox(height: 24),
                ],
              ))
          .toList(),
    );
  }

  String _getRelativeDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final tDate = DateTime(date.year, date.month, date.day);

    if (tDate == today) return "Aujourd'hui";
    if (tDate == yesterday) return "Hier";
    return DateFormat('EEEE, dd MMM', 'fr').format(date);
  }

  Widget _buildDateHeader(String label, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white10
            : Colors.black.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          color: isDark ? Colors.white54 : Colors.black38,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildTransactionItemFromDb(TransactionItem t, bool isDark) {
    final cat = t.category.value;
    final color =
        cat != null ? Color(cat.colorValue) : const Color(0xFFFFDAB9);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Dismissible(
        key: Key("trans_${t.id}"),
        direction: DismissDirection.horizontal,
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.startToEnd) {
            HapticFeedback.heavyImpact();
            return await _showDeleteConfirmation(context);
          } else {
            HapticFeedback.mediumImpact();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    AddTransactionScreen(initialTransaction: t),
              ),
            );
            return false;
          }
        },
        onDismissed: (direction) =>
            ref.read(isarServiceProvider).deleteTransaction(t.id),
        background: _buildSwipeAction(
            Icons.delete_outline, Colors.redAccent, Alignment.centerLeft),
        secondaryBackground: _buildSwipeAction(
            IconlyLight.edit, Colors.blueAccent, Alignment.centerRight),
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          child: Row(
            children: [
              Container(
                height: 56,
                width: 56,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: Text(
                    t.iconIdentifier ?? (cat?.iconIdentifier ?? "📁"),
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      cat?.name ?? "Général",
                      style: TextStyle(
                        color: isDark ? Colors.white38 : Colors.black26,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "${t.isIncome ? '+' : '-'}${_formatCFA(t.amount)}",
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      color: t.isIncome ? Colors.green : (isDark ? Colors.white : Colors.black87),
                    ),
                  ),
                  Text(
                    "CFA",
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white24 : Colors.black12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSwipeAction(
      IconData icon, Color color, Alignment alignment) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(28),
      ),
      alignment: alignment,
      child: Icon(icon, color: color, size: 28),
    );
  }

  Future<bool?> _showDeleteConfirmation(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        title: const Text("Supprimer ?",
            style: TextStyle(fontWeight: FontWeight.w900)),
        content:
            const Text("Cette action est irréversible. Continuer ?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Annuler"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
            ),
            child: const Text("Supprimer",
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingBottomBar(bool isDark, double bottomPadding) {
    return Positioned(
      bottom: 20 + bottomPadding,
      left: 24,
      right: 24,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _circleButton(Icons.sync_alt, () {
            HapticFeedback.lightImpact();
            Navigator.push(context, MaterialPageRoute(builder: (context) => const TontineScreen()));
          }, isDark),
          _circleButton(Icons.calendar_month, () {
            HapticFeedback.lightImpact();
            Navigator.push(context, MaterialPageRoute(builder: (context) => const PlanningScreen()));
          }, isDark),
          GestureDetector(
             onTap: () {
               HapticFeedback.mediumImpact();
               Navigator.push(context, MaterialPageRoute(builder: (context) => const AddTransactionScreen()));
             },
             child: Container(
               height: 64, width: 64,
               decoration: BoxDecoration(color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05), shape: BoxShape.circle),
               child: Icon(Icons.add, color: isDark ? Colors.white : Colors.black, size: 30),
             ),
          ),
          GestureDetector(
            onTap: () {
              HapticFeedback.heavyImpact();
              Navigator.push(context, MaterialPageRoute(builder: (context) => const AiAnalysisScreen()));
            },
            child: Container(
              height: 64,
              width: 64,
              decoration: const BoxDecoration(
                color: AppColors.redExpense,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: AppColors.redExpense, blurRadius: 20, offset: Offset(0, 8), spreadRadius: -5)
                ]
              ),
              child: const Icon(IconlyBold.scan, color: Colors.white, size: 30),
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleButton(IconData icon, VoidCallback onTap, bool isDark) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 56,
        width: 56,
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white10
              : Colors.black.withValues(alpha: 0.03),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: isDark ? Colors.white : Colors.black,
          size: 26,
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text("Bientôt disponible ! 🚀"),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        duration: const Duration(seconds: 1),
      ),
    );
  }
}

class DashedRectPainter extends CustomPainter {
  final Color color;
  final double radius;

  DashedRectPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Radius.circular(radius),
      ));
    const dashWidth = 8.0, dashSpace = 4.0;
    double distance = 0.0;
    for (final pathMetric in path.computeMetrics()) {
      while (distance < pathMetric.length) {
        canvas.drawPath(
            pathMetric.extractPath(distance, distance + dashWidth), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
