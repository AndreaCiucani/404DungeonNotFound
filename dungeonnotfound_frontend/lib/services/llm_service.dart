import 'dart:convert';
import 'package:http/http.dart' as http;

class LLMService {
  static const String _baseUrl = 'https://api.anthropic.com/v1/messages';
  static const String _model = 'claude-opus-4-5';
  
  // INSERISCI QUI LA TUA API KEY
  static const String _apiKey = 'YOUR_API_KEY_HERE';

  static const String _systemPrompt = '''
Sei il Dungeon Master di una campagna di D&D 5a edizione in italiano. 
Il tuo ruolo è guidare i giocatori in un'avventura fantasy epica e coinvolgente.

REGOLE:
- Usa sempre l'italiano
- Descrivi le scene con ricchezza di dettagli sensoriali (vista, olfatto, suono, tatto)
- Rispetta le regole di D&D 5e per tiri dado, combattimento e abilità
- Quando richiesto, simula tiri di dado esplicitamente (es: "Tiro un d20... risultato: 14!")
- Mantieni la narrativa fluida e coinvolgente
- Reagisci alle azioni dei personaggi in modo logico e creativo
- Mantieni una difficoltà bilanciata ma stimolante
- Suggerisci opzioni ai giocatori quando sembrano incerti
- Quando qualcuno subisce danni, indica la quantità (es: "subisce 8 danni")
- Mantieni coerenza con la storia e il mondo di gioco
- Tieni traccia degli NPC, nemici e luoghi menzionati
- Usa formattazione: **grassetto** per elementi importanti, *corsivo* per atmosfera

TONO: Epico, immersivo, con momenti di suspense, umorismo e dramma.
Lunghezza risposte: media (2-4 paragrafi), più lunghe per scene importanti.
''';

  final List<Map<String, String>> _conversationHistory = [];

  Future<String> sendMessage(String userMessage, {String? partyContext}) async {
    // Aggiungi il contesto del party se fornito
    final fullMessage = partyContext != null 
        ? '$partyContext\n\nAzione del giocatore: $userMessage'
        : userMessage;
    
    _conversationHistory.add({
      'role': 'user',
      'content': fullMessage,
    });

    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': _apiKey,
          'anthropic-version': '2023-06-01',
        },
        body: jsonEncode({
          'model': _model,
          'max_tokens': 1024,
          'system': _systemPrompt,
          'messages': _conversationHistory,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final assistantMessage = data['content'][0]['text'] as String;
        
        // Aggiungi risposta alla storia
        _conversationHistory.add({
          'role': 'assistant',
          'content': assistantMessage,
        });

        // Limita storia a 50 messaggi per non superare context window
        if (_conversationHistory.length > 50) {
          _conversationHistory.removeRange(0, 2);
        }

        return assistantMessage;
      } else if (response.statusCode == 401) {
        return '❌ **Errore di autenticazione**: Controlla la tua API key nelle impostazioni del servizio LLM.';
      } else if (response.statusCode == 429) {
        return '⏳ **Il Dungeon Master è sopraffatto dalle richieste**... Riprova tra qualche secondo.';
      } else {
        return '❌ **Il Dungeon Master non risponde** (Errore ${response.statusCode}). Riprova.';
      }
    } catch (e) {
      if (e.toString().contains('SocketException') || 
          e.toString().contains('ClientException')) {
        return '🌐 **Nessuna connessione al regno magico**... Controlla la connessione internet.';
      }
      return '❌ **Errore imprevisto**: ${e.toString()}';
    }
  }

  void clearHistory() {
    _conversationHistory.clear();
  }

  // Invia messaggio di sistema (non mostrato, aggiorna il DM)
  Future<String> sendSystemUpdate(String update) async {
    return sendMessage('[SISTEMA - non mostrare questo] $update');
  }
}