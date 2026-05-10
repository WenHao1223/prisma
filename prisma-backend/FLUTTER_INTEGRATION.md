# Flutter ↔ Prisma Backend Integration Guide

## Base URL

```
Development:  http://localhost:8000
Production:   https://your-domain.com
```

---

## 1. Text Chat (`chat_service.dart` replacement)

Replace the mock `ChatService` with real HTTP calls.

### Request

```dart
// POST /api/v1/chat
final response = await http.post(
  Uri.parse('$baseUrl/api/v1/chat'),
  headers: {'Content-Type': 'application/json'},
  body: jsonEncode({
    'user_id': userId,          // unique per user, e.g. device ID or auth UID
    'message': userMessage,
    'financial_context': {      // optional — attach from TransactionProvider
      'total_earnings': summary.totalEarnings,
      'total_expenses': summary.totalExpenses,
      'total_debt': summary.totalDebt,
      'savings': summary.savings,
      'monthly_budget': summary.monthlyBudget,
      'monthly_spending': summary.monthlySpending,
      'goal_progress': summary.goalProgress,
      'goal_description': summary.goalDescription,
      'recent_transactions': summary.recentTransactions.map((t) => t.toMap()).toList(),
    },
  }),
);

final data = jsonDecode(response.body);
final assistantMessage = ChatMessage.fromMap(data['message']);
```

### Response shape

```json
{
  "message": {
    "id": "uuid",
    "role": "assistant",
    "content": "Your balance is MYR 5,499.77 ...",
    "timestamp": "2024-05-01T10:00:00Z"
  },
  "tools_used": ["get_financial_summary"],
  "reasoning_steps": []   // empty in production mode
}
```

---

## 2. Chat History

```dart
// GET /api/v1/chat/history/{user_id}
final response = await http.get(
  Uri.parse('$baseUrl/api/v1/chat/history/$userId'),
);
final data = jsonDecode(response.body);
final messages = (data['messages'] as List)
    .map((m) => ChatMessage.fromMap(m))
    .toList();
```

---

## 3. Clear History

```dart
// DELETE /api/v1/chat/history/{user_id}
await http.delete(Uri.parse('$baseUrl/api/v1/chat/history/$userId'));
```

---

## 4. Voice Call (WebSocket)

```dart
import 'package:web_socket_channel/web_socket_channel.dart';

// Connect
final channel = WebSocketChannel.connect(
  Uri.parse('ws://localhost:8000/api/v1/voice/$userId'),
);

// Send raw PCM audio chunks (binary)
channel.sink.add(pcmBytes);   // Uint8List

// Signal end of utterance
channel.sink.add(jsonEncode({'type': 'end_of_speech'}));

// Listen for responses
channel.stream.listen((event) {
  final frame = jsonDecode(event as String);
  switch (frame['type']) {
    case 'transcript':
      // Show what the user said
      print(frame['transcript']);
      break;
    case 'response':
      // Show agent text reply
      print(frame['text']);
      // Decode and play MP3 audio
      final audioBytes = base64Decode(frame['audio_b64']);
      _audioPlayer.playBytes(audioBytes);
      break;
    case 'error':
      print('Error: ${frame['text']}');
      break;
  }
});
```

---

## 5. Recommended `pubspec.yaml` additions

```yaml
dependencies:
  http: ^1.2.0
  web_socket_channel: ^2.4.0
  just_audio: ^0.9.36       # for MP3 playback
  record: ^5.0.4             # for microphone capture
```

---

## 6. User ID strategy

For Feat 1, use a stable device-local ID:

```dart
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

Future<String> getUserId() async {
  final prefs = await SharedPreferences.getInstance();
  var id = prefs.getString('prisma_user_id');
  if (id == null) {
    id = const Uuid().v4();
    await prefs.setString('prisma_user_id', id);
  }
  return id;
}
```
