class AIService {
  static List<Map<String, String>> history = [];

  static Future<String> sendMessage(String message) async {
    history.add({
      'role': 'user',
      'content': message,
    });

    await Future.delayed(const Duration(seconds: 1));

    String response;

    if (message.toLowerCase().contains('spend')) {
      response =
      'You spent more than usual this week. Consider reducing impulse purchases.';
    } else if (message.toLowerCase().contains('goal')) {
      response =
      'Your savings goal is currently 72% complete.';
    } else {
      response =
      'I analyzed your financial behavior and found stable spending patterns overall.';
    }

    history.add({
      'role': 'assistant',
      'content': response,
    });

    return response;
  }

  static List<Map<String, String>> getHistory() {
    return history;
  }
}