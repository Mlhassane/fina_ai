import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconly/iconly.dart';
import 'package:intl/intl.dart'; 
import '../providers/isar_providers.dart';
import '../theme/app_colors.dart';
import '../services/groq_service.dart';

class AiAnalysisScreen extends ConsumerStatefulWidget {
  const AiAnalysisScreen({super.key});

  @override
  ConsumerState<AiAnalysisScreen> createState() => _AiAnalysisScreenState();
}

class ChatMessage {
  final String role; // "ai" or "user"
  final String content;
  ChatMessage({required this.role, required this.content});
}

class _AiAnalysisScreenState extends ConsumerState<AiAnalysisScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GroqService _groqService = GroqService();

  bool _isAnalyzing = true;
  List<ChatMessage> _messages = [];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
       vsync: this,
       duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _generateInsights();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 300), () {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    }
  }

  Future<void> _generateInsights() async {
    final db = ref.read(isarServiceProvider);
    final transactions = await db.getAllTransactions();
    
    if (transactions.isEmpty) {
      setState(() {
        _isAnalyzing = false;
        _messages.add(ChatMessage(role: "ai", content: "Bienvenue sur Fina AI ! Je suis votre assistant financier intelligent propulsé par Groq. Pour que je puisse faire une analyse de votre gestion, veuillez ajouter vos premières dépenses et revenus."));
      });
      return;
    }

    final now = DateTime.now();
    List<Map<String, dynamic>> monthTransactions = [];

    for (var t in transactions) {
      if (t.date.year == now.year && t.date.month == now.month) {
         monthTransactions.add({
           "titre": t.title,
           "montant": t.amount,
           "type": t.isIncome ? "Revenu" : "Dépense",
           "categorie": t.category.value?.name ?? "Autre",
           "date": t.date.toIso8601String()
         });
      }
    }

    final jsonString = jsonEncode({"transactions_du_mois": monthTransactions});

    final groqResponse = await _groqService.analyzeTransactions(jsonString);

    if (mounted) {
      setState(() {
        _isAnalyzing = false;
        _messages.add(ChatMessage(role: "ai", content: groqResponse));
      });
      _scrollToBottom();
    }
  }

  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(role: "user", content: text));
      _isAnalyzing = true;
    });
    _textController.clear();
    _scrollToBottom();
    FocusScope.of(context).unfocus();

    final response = await _groqService.sendChatMessage(text);

    if (mounted) {
      setState(() {
        _isAnalyzing = false;
        _messages.add(ChatMessage(role: "ai", content: response));
      });
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        title: Text(
          "Fina AI Analyst",
          style: TextStyle(fontWeight: FontWeight.w900, color: isDark ? Colors.white : Colors.black),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: isDark ? Colors.white : Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.all(24.0),
                children: [
                  // AI Avatar
                  Center(
                    child: Container(
                      height: 100,
                      width: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [AppColors.accent, AppColors.redExpense],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.3),
                            blurRadius: 30,
                            spreadRadius: _isAnalyzing ? _pulseController.value * 10 : 5,
                          )
                        ],
                      ),
                      child: Center(
                        child: AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, child) {
                            return Transform.scale(
                              scale: _isAnalyzing ? 1.0 + (_pulseController.value * 0.1) : 1.0,
                              child: const Icon(IconlyBold.scan, color: Colors.white, size: 40),
                            );
                          }
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  
                  // Chat Bubbles
                  ..._messages.map((msg) => _buildChatBubble(msg, isDark)),

                  if (_isAnalyzing && _messages.isNotEmpty && _messages.last.role == "user")
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                         margin: const EdgeInsets.only(bottom: 20),
                         padding: const EdgeInsets.all(16),
                         decoration: BoxDecoration(
                           color: isDark ? AppColors.surfaceDark : Colors.white,
                           borderRadius: BorderRadius.circular(20),
                         ),
                         child: const SizedBox(
                           height: 20, width: 20,
                           child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
                         ),
                      ),
                    ),

                  const SizedBox(height: 20),
                  
                  if (!_isAnalyzing && _messages.isNotEmpty)
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                         _suggestionChip("Optimiser le budget", Icons.trending_down, isDark),
                         _suggestionChip("Gérer mes dettes", Icons.receipt_long, isDark),
                         _suggestionChip("Prévoir mes dépenses", Icons.update, isDark),
                      ],
                    )
                ],
              ),
            ),
            
            // Bottom Input
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : Colors.white,
                boxShadow: [
                   BoxShadow(color: Colors.black.withValues(alpha: 0.02), offset: const Offset(0, -5), blurRadius: 10)
                ]
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: TextField(
                        controller: _textController,
                        onSubmitted: _sendMessage,
                        style: TextStyle(color: isDark ? Colors.white : Colors.black),
                        decoration: const InputDecoration(
                          hintText: "Posez une question...",
                          border: InputBorder.none,
                          hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () => _sendMessage(_textController.text),
                    child: Container(
                      height: 48, width: 48,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(IconlyLight.send, color: Colors.white, size: 20),
                    ),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildChatBubble(ChatMessage msg, bool isDark) {
    bool isAi = msg.role == "ai";
    return Align(
      alignment: isAi ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(20),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
        decoration: BoxDecoration(
          color: isAi ? (isDark ? AppColors.surfaceDark : Colors.white) : AppColors.accent,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(30),
            topRight: const Radius.circular(30),
            bottomLeft: Radius.circular(isAi ? 4 : 30),
            bottomRight: Radius.circular(isAi ? 30 : 4),
          ),
          boxShadow: [
             if (isAi) BoxShadow(
               color: Colors.black.withValues(alpha: 0.05),
               blurRadius: 15,
               offset: const Offset(0, 5),
             )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isAi)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  "FINA IA",
                  style: TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w900,
                    fontSize: 10,
                    letterSpacing: 1,
                  ),
                ),
              ),
            _buildFormattedText(msg.content, isDark, isAi),
          ],
        ),
      ),
    );
  }

  Widget _suggestionChip(String label, IconData icon, bool isDark) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        _textController.text = label;
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: isDark ? Colors.white24 : Colors.black12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isDark ? Colors.white70 : Colors.black54),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: isDark ? Colors.white : Colors.black)),
          ],
        ),
      ),
    );
  }

  Widget _buildFormattedText(String text, bool isDark, bool isAi) {
    final spans = <TextSpan>[];
    final parts = text.split('**');
    Color textColor = isAi ? (isDark ? Colors.white : Colors.black87) : Colors.white;
    
    for (int i = 0; i < parts.length; i++) {
       spans.add(TextSpan(
         text: parts[i],
         style: TextStyle(
           color: textColor,
           fontSize: 15,
           height: 1.5,
           fontWeight: i % 2 != 0 ? FontWeight.w900 : FontWeight.w500,
         )
       ));
    }
    
    return RichText(text: TextSpan(children: spans));
  }
}
