import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/account.dart';
import '../providers/isar_providers.dart';
import '../services/smart_parser_service.dart';
import '../services/groq_service.dart';
import '../theme/app_colors.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  final TransactionItem? initialTransaction;
  const AddTransactionScreen({super.key, this.initialTransaction});

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _tagController = TextEditingController();
  final TextEditingController _magicController = TextEditingController();
  
  CategoryItem? _selectedCategory;
  AccountItem? _selectedAccount;
  DateTime _selectedDate = DateTime.now();
  String _frequency = "Une fois";
  bool _isIncome = false;
  String? _detectedEmoji;
  double _remainingInBudget = 0;
  
  bool _isRecording = false;
  bool _isTranscribing = false;
  late final AudioRecorder _audioRecorder;

  @override
  void initState() {
    super.initState();
    _audioRecorder = AudioRecorder();
    if (widget.initialTransaction != null) {
      _titleController.text = widget.initialTransaction!.title;
      _amountController.text = widget.initialTransaction!.amount.toInt().toString();
      _selectedDate = widget.initialTransaction!.date;
      _isIncome = widget.initialTransaction!.isIncome;
      _detectedEmoji = widget.initialTransaction!.iconIdentifier;
    }
    _titleController.addListener(_onTitleChanged);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _tagController.dispose();
    _magicController.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      final path = await _audioRecorder.stop();
      setState(() {
        _isRecording = false;
        _isTranscribing = true;
      });
      if (path != null) {
        final text = await GroqService().transcribeAudio(path);
        if (text != null && mounted) {
           _magicController.text = text;
           _onMagicInputSubmitted(text);
        }
      }
      if (mounted) setState(() => _isTranscribing = false);
    } else {
      if (await Permission.microphone.request().isGranted) {
        final dir = await getApplicationDocumentsDirectory();
        final path = '${dir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _audioRecorder.start(const RecordConfig(), path: path);
        setState(() => _isRecording = true);
      }
    }
  }

  String _formatCFA(double amount) {
    return NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0).format(amount).trim();
  }

  void _onTitleChanged() {
    final text = _titleController.text;
    final emoji = SmartParserService.getEmojiForText(text);
    final group = SmartParserService.getGroupForText(text);
    
    final categories = ref.read(categoryStreamProvider).value ?? [];

    if (emoji != null || group != null) {
      setState(() {
        if (emoji != null) _detectedEmoji = emoji;
        if (group != null) {
          final match = categories.where((c) => 
            c.name.toLowerCase().contains(group.toLowerCase()) || 
            group.toLowerCase().contains(c.name.toLowerCase())
          ).toList();
          
          if (match.isNotEmpty) {
            _selectedCategory = match.first;
            _updateRemainingBudget();
          }
        }
      });
    }
  }

  void _onMagicInputSubmitted(String value) {
    if (value.isEmpty) return;
    final result = SmartParserService.parseNaturalLanguage(value);
    
    setState(() {
       if (result.amount != null && result.amount! > 0) {
         _amountController.text = result.amount!.toInt().toString();
       }
       _titleController.text = value; 
       if (result.date != null) {
         _selectedDate = result.date!;
       }
    });
    // title controller listener will auto-trigger category extraction
    FocusScope.of(context).unfocus();
  }

  Future<void> _updateRemainingBudget() async {
    if (_selectedCategory == null) return;
    final db = ref.read(isarServiceProvider);
    final transactions = await db.getAllTransactions();
    double spent = 0;
    for (var t in transactions) {
      if (!t.isIncome && t.category.value?.id == _selectedCategory!.id) {
        spent += t.amount;
      }
    }
    final limit = _selectedCategory!.budgetLimit ?? 100000.0;
    if (mounted) setState(() => _remainingInBudget = limit - spent);
  }

  void _save() async {
    final title = _titleController.text;
    final cleanAmount = _amountController.text.replaceAll('CFA', '').replaceAll(' ', '').trim();
    final amount = double.tryParse(cleanAmount) ?? 0.0;

    if (title.isEmpty) return;
    if (amount <= 0) return;

    try {
      final db = ref.read(isarServiceProvider);
      final transaction = widget.initialTransaction ?? TransactionItem();
      transaction.title = title;
      transaction.amount = amount;
      transaction.date = _selectedDate;
      transaction.isIncome = _isIncome;
      transaction.iconIdentifier = _detectedEmoji ?? _selectedCategory?.iconIdentifier;
      
      transaction.category.value = _selectedCategory;
      transaction.account.value = _selectedAccount;

      await db.saveTransaction(transaction);
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur : $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoryStreamProvider);
    final accountsAsync = ref.watch(accountProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.black26)),
          const SizedBox(width: 8),
        ],
        automaticallyImplyLeading: false,
      ),
      body: categoriesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text("Erreur : $err")),
        data: (categories) => accountsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text("Erreur : $err")),
          data: (accounts) {
            // Initial selection logic
            if (_selectedCategory == null && categories.isNotEmpty) {
               _selectedCategory = widget.initialTransaction != null 
                  ? categories.firstWhere((c) => c.id == widget.initialTransaction!.category.value?.id, orElse: () => categories.first)
                  : categories.first;
               _updateRemainingBudget();
            }
            if (_selectedAccount == null && accounts.isNotEmpty) {
               _selectedAccount = widget.initialTransaction != null 
                  ? accounts.firstWhere((a) => a.id == widget.initialTransaction!.account.value?.id, orElse: () => accounts.first)
                  : accounts.first;
            }

            return SafeArea(
              child: Column(
                children: [
                   Expanded(
                     child: SingleChildScrollView(
                       padding: const EdgeInsets.symmetric(horizontal: 32),
                       child: Column(
                         crossAxisAlignment: CrossAxisAlignment.start,
                         children: [
                            Row(
                              children: [
                                _infoChip(DateFormat('dd MMM', 'fr').format(_selectedDate).toLowerCase(), true, _pickDate),
                                const SizedBox(width: 8),
                                _infoChip(_frequency.toLowerCase(), true, _pickFrequency),
                                const SizedBox(width: 8),
                                _infoChip(_selectedAccount?.name.toLowerCase() ?? "compte", true, _pickAccount),
                              ],
                            ),
                            const SizedBox(height: 24),
                            _buildMagicInput(),
                            const SizedBox(height: 32),
                            TextField(
                              controller: _titleController,
                              style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: Colors.black87, letterSpacing: -1),
                              decoration: const InputDecoration(hintText: "C'est pour quoi ?", border: InputBorder.none, hintStyle: TextStyle(color: Colors.black12)),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.04), borderRadius: BorderRadius.circular(16)),
                                  child: Row(children: [
                                      _toggleButton("-", !_isIncome, () => setState(() => _isIncome = false)),
                                      _toggleButton("+", _isIncome, () => setState(() => _isIncome = true)),
                                  ]),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: TextField(
                                    controller: _amountController,
                                    keyboardType: TextInputType.number,
                                    style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: _isIncome ? Colors.green : AppColors.redExpense),
                                    decoration: const InputDecoration(suffixText: " CFA", border: InputBorder.none),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 30),
                            _categoryPill(_selectedCategory, () => _pickCategory(categories)),
                            if (_selectedCategory != null && !_isIncome)
                               Padding(
                                 padding: const EdgeInsets.all(12.0),
                                 child: Text("${_formatCFA(_remainingInBudget)} CFA restant ce mois", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black38)),
                               ),
                         ],
                       ),
                     ),
                   ),
                   _buildActionArea(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildMagicInput() {
    return Container(
       padding: const EdgeInsets.symmetric(horizontal: 16),
       decoration: BoxDecoration(
          color: AppColors.accent.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
       ),
       child: TextField(
         controller: _magicController,
         onSubmitted: _onMagicInputSubmitted,
         readOnly: _isRecording || _isTranscribing,
         style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.accent),
         decoration: InputDecoration(
            icon: _isTranscribing 
               ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent))
               : GestureDetector(
                   onTap: _toggleRecording,
                   child: AnimatedContainer(
                     duration: const Duration(milliseconds: 300),
                     padding: const EdgeInsets.all(8),
                     decoration: BoxDecoration(
                       shape: BoxShape.circle,
                       color: _isRecording ? Colors.red.withValues(alpha: 0.1) : Colors.transparent,
                     ),
                     child: Icon(Icons.mic, color: _isRecording ? Colors.red : AppColors.accent),
                   ),
                 ),
            hintText: _isTranscribing ? "Analyse en cours..." : (_isRecording ? "Écoute en cours..." : "Saisie magique/vocale..."),
            hintStyle: const TextStyle(color: Colors.black38, fontWeight: FontWeight.normal),
            border: InputBorder.none,
         ),
       ),
    );
  }

  Widget _toggleButton(String label, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44, height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: isActive ? (label == "+" ? const Color(0xFF7CB342) : AppColors.redExpense) : Colors.transparent, borderRadius: BorderRadius.circular(12)),
        child: Text(label, style: TextStyle(color: isActive ? Colors.white : Colors.black26, fontSize: 24, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _categoryPill(CategoryItem? cat, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.black12, width: 2)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(cat?.iconIdentifier ?? "📁", style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Text(cat?.name ?? "Catégorie", style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, size: 20, color: Colors.black26),
          ],
        ),
      ),
    );
  }

  Widget _buildActionArea() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          Container(
             height: 64, width: 64,
             decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.04), borderRadius: BorderRadius.circular(24)),
             child: IconButton(onPressed: () {}, icon: const Icon(Icons.tag, color: Colors.black26)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: _save,
              child: Container(
                height: 64, 
                decoration: BoxDecoration(color: const Color(0xFF2D2D2D), borderRadius: BorderRadius.circular(24)), 
                child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.check_rounded, color: Colors.white, size: 24),
                    SizedBox(width: 8),
                    Text("Enregistrer", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _pickAccount() {
    final accounts = ref.read(accountProvider).value ?? [];
    showModalBottomSheet(context: context, builder: (context) => Container(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: accounts.map((a) => ListTile(title: Text(a.name), onTap: () { setState(() => _selectedAccount = a); Navigator.pop(context); })).toList()),
    ));
  }

  Widget _infoChip(String label, bool isEditable, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.04), borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.black54)),
            if (isEditable) const Icon(Icons.keyboard_arrow_down, size: 14, color: Colors.black26),
        ]),
      ),
    );
  }



  Future<void> _pickDate() async {
    final picked = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2020), lastDate: DateTime(2030));
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _pickFrequency() {
    final freqs = ["Une fois", "Quotidien", "Hebdo", "Mensuel"];
    showModalBottomSheet(context: context, builder: (context) => Container(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: freqs.map((f) => ListTile(title: Text(f), onTap: () { setState(() => _frequency = f); Navigator.pop(context); })).toList()),
    ));
  }

  void _pickCategory(List<CategoryItem> categories) {
    showModalBottomSheet(context: context, builder: (context) => Container(
      padding: const EdgeInsets.all(24),
      child: ListView.builder(itemCount: categories.length, itemBuilder: (context, i) {
        final c = categories[i];
        return ListTile(leading: Text(c.iconIdentifier), title: Text(c.name), onTap: () {
          setState(() { _selectedCategory = c; _updateRemainingBudget(); });
          Navigator.pop(context);
        });
      }),
    ));
  }
}
