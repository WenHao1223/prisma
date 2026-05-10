import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/chat_message.dart';
import '../models/financial_summary.dart';

class ChatService {
  ChatService({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;

  Uri get _baseUri {
    const configured = String.fromEnvironment('PRISMA_AGENT_HTTP_URL');
    if (configured.isNotEmpty) {
      return Uri.parse(configured);
    }

    if (kIsWeb) {
      return Uri.parse('http://localhost:8000');
    }

    return switch (defaultTargetPlatform) {
      TargetPlatform.android => Uri.parse('http://10.0.2.2:8000'),
      _ => Uri.parse('http://localhost:8000'),
    };
  }

  Uri _chatUri() => _baseUri.replace(path: '/api/v1/chat');

  Uri _historyUri(String userId) =>
      _baseUri.replace(path: '/api/v1/chat/history/$userId');

  Uri _voiceUri(String userId) {
    final wsScheme = _baseUri.scheme == 'https' ? 'wss' : 'ws';
    return _baseUri.replace(
      scheme: wsScheme,
      path: '/api/v1/voice/$userId',
    );
  }

  Future<List<ChatMessage>> loadHistory({required String userId}) async {
    final response = await _httpClient.get(_historyUri(userId));

    if (response.statusCode != 200) {
      throw ChatServiceException('Failed to load chat history.');
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final messages = (payload['messages'] as List<dynamic>? ?? <dynamic>[])
        .cast<Map<String, dynamic>>();

    return messages.map(ChatMessage.fromMap).toList();
  }

  Future<ChatMessage> sendMessage({
    required String userId,
    required String userMessage,
    FinancialSummary? financialSummary,
    String? consultantMode,
    String? consultantTone,
    List<String>? contextChips,
    String? userName,
  }) async {
    final payload = <String, dynamic>{
      'user_id': userId,
      'message': userMessage,
      if (financialSummary != null)
        'financial_context': _mapFinancialContext(financialSummary),
    };

    if (userName != null) {
      payload['user_name'] = userName;
    }
    if (consultantMode != null) {
      payload['consultant_mode'] = consultantMode;
    }
    if (consultantTone != null) {
      payload['consultant_tone'] = consultantTone;
    }
    if (contextChips != null && contextChips.isNotEmpty) {
      payload['context_chips'] = contextChips;
    }

    final response = await _httpClient.post(
      _chatUri(),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode != 200) {
      throw ChatServiceException('Failed to get agent response.');
    }

    final responsePayload = jsonDecode(response.body) as Map<String, dynamic>;
    return ChatMessage.fromMap(
      responsePayload['message'] as Map<String, dynamic>,
    );
  }

  Future<void> clearHistory({required String userId}) async {
    final response = await _httpClient.delete(_historyUri(userId));

    if (response.statusCode != 204) {
      throw ChatServiceException('Failed to clear chat history.');
    }
  }

  VoiceSession connectVoiceSession({required String userId}) {
    return VoiceSession._(WebSocketChannel.connect(_voiceUri(userId)));
  }

  Map<String, dynamic> _mapFinancialContext(FinancialSummary summary) {
    return {
      'total_earnings': summary.totalEarnings,
      'total_expenses': summary.totalExpenses,
      'total_debt': summary.totalDebt,
      'savings': summary.savings,
      'monthly_budget': summary.monthlyBudget,
      'monthly_spending': summary.monthlySpending,
      'goal_progress': summary.goalProgress,
      'goal_description': summary.goalDescription,
      'recent_transactions': summary.recentTransactions
          .map(
            (transaction) => {
              'id': transaction.id,
              'title': transaction.title,
              'amount': transaction.amount,
              'type': transaction.type.name,
              'category': transaction.category.name,
              'date': transaction.date.toIso8601String(),
              'description': transaction.description,
            },
          )
          .toList(),
    };
  }
}

class VoiceSession {
  VoiceSession._(this._channel) {
    _subscription = _channel.stream.listen(
      _handleMessage,
      onError: (Object error, StackTrace stackTrace) {
        _eventsController.add(
          VoiceServerEvent.error('Voice connection failed: $error'),
        );
      },
      onDone: () {
        _eventsController.add(const VoiceServerEvent.disconnected());
      },
    );
  }

  final WebSocketChannel _channel;
  final StreamController<VoiceServerEvent> _eventsController =
      StreamController<VoiceServerEvent>.broadcast();
  StreamSubscription<dynamic>? _subscription;

  Stream<VoiceServerEvent> get events => _eventsController.stream;

  void sendAudioChunk(Uint8List chunk) {
    _channel.sink.add(chunk);
  }

  void sendEndOfSpeech() {
    _channel.sink.add(jsonEncode({'type': 'end_of_speech'}));
  }

  Future<void> close() async {
    await _subscription?.cancel();
    await _channel.sink.close();
    await _eventsController.close();
  }

  void _handleMessage(dynamic message) {
    if (message is! String) {
      return;
    }

    final payload = jsonDecode(message) as Map<String, dynamic>;
    final type = payload['type'] as String? ?? 'error';

    switch (type) {
      case 'transcript':
        _eventsController.add(
          VoiceServerEvent.transcript(payload['transcript'] as String? ?? ''),
        );
        break;
      case 'response':
        final audioB64 = payload['audio_b64'] as String?;
        _eventsController.add(
          VoiceServerEvent.response(
            text: payload['text'] as String? ?? '',
            audioBytes: audioB64 == null ? null : base64Decode(audioB64),
          ),
        );
        break;
      case 'error':
        _eventsController.add(
          VoiceServerEvent.error(
            payload['text'] as String? ?? 'Voice session failed.',
          ),
        );
        break;
      default:
        _eventsController.add(
          VoiceServerEvent.error('Unknown voice event: $type'),
        );
        break;
    }
  }
}

class VoiceServerEvent {
  const VoiceServerEvent._({
    required this.type,
    this.transcript,
    this.text,
    this.audioBytes,
    this.errorMessage,
  });

  const VoiceServerEvent.transcript(String transcript)
      : this._(type: VoiceServerEventType.transcript, transcript: transcript);

  const VoiceServerEvent.response({
    required String text,
    Uint8List? audioBytes,
  }) : this._(
          type: VoiceServerEventType.response,
          text: text,
          audioBytes: audioBytes,
        );

  const VoiceServerEvent.error(String message)
      : this._(type: VoiceServerEventType.error, errorMessage: message);

  const VoiceServerEvent.disconnected()
      : this._(type: VoiceServerEventType.disconnected);

  final VoiceServerEventType type;
  final String? transcript;
  final String? text;
  final Uint8List? audioBytes;
  final String? errorMessage;
}

enum VoiceServerEventType { transcript, response, error, disconnected }

class ChatServiceException implements Exception {
  ChatServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
