import 'dart:convert';
import 'package:http/http.dart' as http;

class GroqService {
  // IMPORTANT: Remplacez cette clé par votre vraie clé API Groq
  // Idéalement, à stocker dans Flutter_dotenv (.env)
  static const String apiKey = "VOTRE_CLE_API_GROQ_ICI";
  static const String apiUrl = "https://api.groq.com/openai/v1/chat/completions";

  // Liste des messages pour maintenir le contexte du chat
  final List<Map<String, String>> _messages = [
    {
      "role": "system",
      "content": "Tu es Fina AI, un excellent assistant financier personnel conçu pour l'Afrique francophone. Ton ton est chaleureux, professionnel et encourageant. Tu réponds sous forme de markdown clair et concis. Si on te donne des transactions, analyse-les brièvement."
    }
  ];

  Future<String> analyzeTransactions(String transactionsJson) async {
    _messages.add({
      "role": "user",
      "content": "Voici mes transactions du mois au format JSON. Fais-moi une analyse TRES COURTE de ma situation (3 points à puces), en identifiant ma plus grosse dépense et si je suis dans le rouge. Sois rassurant. JSON: $transactionsJson"
    });

    return await _queryGroq();
  }

  Future<String> sendChatMessage(String message) async {
    _messages.add({
      "role": "user",
      "content": message
    });

    return await _queryGroq();
  }

  Future<String> _queryGroq() async {
    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          "model": "llama3-70b-8192", // Modèle ultra rapide et intelligent
          "messages": _messages,
          "temperature": 0.5,
          "max_tokens": 512,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final aiMessage = data['choices'][0]['message']['content'];
        
        // Ajouter la réponse de l'IA à l'historique
        _messages.add({
          "role": "assistant",
          "content": aiMessage
        });

        return aiMessage;
      } else {
        return "⚠️ Erreur API Groq (${response.statusCode}): ${response.body}";
      }
    } catch (e) {
      return "⚠️ Impossible de se connecter à Groq : $e";
    }
  }

  // --- NOUVEAU : Fonction de suggestion d'émojis ---
  Future<List<String>> suggestEmojis(String categoryName) async {
    if (categoryName.trim().isEmpty) return ['📁', '🏷️', '📦'];
    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          "model": "llama3-70b-8192",
          "messages": [
            {
              "role": "system",
              "content": "Tu es un extracteur d'émojis. L'utilisateur va te donner un nom de catégorie de dépenses (ex: Loyer, Transport). Réponds EXACTEMENT ET UNIQUEMENT par 5 émojis pertinents, séparés par des virgules, sans aucun autre texte."
            },
            {
              "role": "user",
              "content": categoryName
            }
          ],
          "temperature": 0.3,
          "max_tokens": 10,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final aiMessage = data['choices'][0]['message']['content'] as String;
        List<String> emojis = aiMessage.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        if (emojis.length > 5) emojis = emojis.sublist(0, 5);
        return emojis.isEmpty ? ['📁', '🏷️', '📦'] : emojis;
      }
    } catch (_) {}
    return ['📁', '🏷️', '📦'];
  }

  // --- NOUVEAU : Fonction de transcription audio via Whisper ---
  static const String audioApiUrl = "https://api.groq.com/openai/v1/audio/transcriptions";

  Future<String?> transcribeAudio(String filePath) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse(audioApiUrl));
      request.headers['Authorization'] = 'Bearer $apiKey';
      
      // Paramètres Groq Whisper
      request.fields['model'] = 'whisper-large-v3';
      request.fields['language'] = 'fr'; // Optionnel mais recommandé
      
      // Ajouter le fichier audio
      request.files.add(await http.MultipartFile.fromPath('file', filePath));
      
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['text']; // Retourne le texte transcrit
      } else {
        print("Erreur Whisper: ${response.body}");
        return null;
      }
    } catch (e) {
      print("Erreur globale Whisper: $e");
      return null;
    }
  }
}
