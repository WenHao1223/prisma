import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import '../models/chat_message.dart';
import '../models/financial_summary.dart';
import '../services/chat_service.dart';
import '../services/user_service.dart';

enum ConsultantMode { saving, debtRecovery, balanced }

class ChatProvider extends ChangeNotifier {
  ChatProvider({
    ChatService? chatService,
    UserService? userService,
    AudioRecorder? audioRecorder,
    AudioPlayer? audioPlayer,
  })  : _chatService = chatService ?? ChatService(),
        _userService = userService ?? UserService(),
        _audioRecorder = audioRecorder ?? AudioRecorder(),
        _audioPlayer = audioPlayer ?? AudioPlayer();

  final ChatService _chatService;
  final UserService _userService;
  final AudioRecorder _audioRecorder;
  final AudioPlayer _audioPlayer;

  final List<ChatMessage> _messages = [];

  StreamSubscription<VoiceServerEvent>? _voiceSubscription;
  StreamSubscription<Uint8List>? _recordingSubscription;
  VoiceSession? _voiceSession;

  String? _userId;
  UserProfile? _profile;
  bool _isLoading = false;
  bool _isVoiceConnecting = false;
  bool _isRecording = false;
  bool _hasInitialized = false;
  String _error = '';
  String _voiceStatus = 'Voice ready';

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isLoading => _isLoading;
  bool get isVoiceConnecting => _isVoiceConnecting;
  bool get isRecording => _isRecording;
  bool get hasMemory => _messages.length >= 2;
  String get error => _error;
  String get voiceStatus => _voiceStatus;
  String get userFirstName {
    final name = _profile?.name.trim();
    if (name == null || name.isEmpty) {
      return 'there';
    }
    return name.split(' ').first;
  }

  Future<void> initializeChat() async {
    if (_hasInitialized) {
      return;
    }

    _hasInitialized = true;
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      _profile = await _userService.getProfile();
      _userId = await _resolveUserId();
      final history = await _chatService.loadHistory(userId: _userId!);

      _messages
        ..clear()
        ..addAll(history);

      if (_messages.isEmpty) {
        _messages.add(_buildWelcomeMessage());
      }
    } catch (_) {
      _profile ??= await _safeProfile();
      _error = 'Unable to load chat history. Using local session instead.';
      if (_messages.isEmpty) {
        _messages.add(_buildWelcomeMessage());
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> sendMessage(
    String text, {
    FinancialSummary? financialSummary,
  }) async {
    if (text.trim().isEmpty) {
      return;
    }

    await _ensureUserId();

    final userMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      role: MessageRole.user,
      content: text,
    );

    _messages.add(userMessage);
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      _profile ??= await _safeProfile();
      final response = await _chatService.sendMessage(
        userId: _userId!,
        userMessage: text,
        financialSummary: financialSummary,
        consultantMode: modeFor(financialSummary).name,
        consultantTone: toneLabelFor(financialSummary),
        contextChips: buildContextChips(financialSummary),
        userName: _profile?.name,
      );
      _messages.add(response);
    } catch (_) {
      _error = 'Failed to get response from the agent.';
      _messages.add(
        ChatMessage(
          id: 'error-${DateTime.now().millisecondsSinceEpoch}',
          role: MessageRole.assistant,
          content: _error,
        ),
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> startVoiceCapture() async {
    await _ensureUserId();

    if (_isRecording || _isVoiceConnecting) {
      return;
    }

    _error = '';
    _voiceStatus = 'Checking microphone...';
    _isVoiceConnecting = true;
    notifyListeners();

    try {
      if (!await _audioRecorder.hasPermission()) {
        throw ChatServiceException('Microphone permission was denied.');
      }

      await _ensureVoiceSession();
      await _audioPlayer.stop();

      final stream = await _audioRecorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );

      _recordingSubscription = stream.listen(
        _voiceSession?.sendAudioChunk,
        onError: (_) {
          _error = 'Microphone stream failed.';
          _voiceStatus = 'Voice unavailable';
          notifyListeners();
        },
      );

      _isRecording = true;
      _voiceStatus = 'Listening... tap mic again to stop';
    } catch (e) {
      _error = e.toString();
      _voiceStatus = 'Voice unavailable';
    } finally {
      _isVoiceConnecting = false;
      notifyListeners();
    }
  }

  Future<void> stopVoiceCapture() async {
    if (!_isRecording) {
      return;
    }

    _isRecording = false;
    _voiceStatus = 'Processing voice message...';
    notifyListeners();

    await _recordingSubscription?.cancel();
    _recordingSubscription = null;
    await _audioRecorder.stop();
    _voiceSession?.sendEndOfSpeech();
  }

  Future<void> clearChat() async {
    await _ensureUserId();

    try {
      await _chatService.clearHistory(userId: _userId!);
    } catch (_) {
      _error = 'Failed to clear chat history on the server.';
    }

    _messages
      ..clear()
      ..add(_buildWelcomeMessage());
    notifyListeners();
  }

  String get contextSummary {
    if (_messages.length < 2) {
      return 'New conversation';
    }
    return 'Conversation with ${_messages.length - 1} messages';
  }

  ConsultantMode modeFor(FinancialSummary? summary) {
    if (summary == null) {
      return ConsultantMode.balanced;
    }

    final goalText = summary.goalDescription.toLowerCase();
    final isSavingsGoal =
        goalText.contains('save') || goalText.contains('goal') || summary.goalProgress >= 40;
    final isDebtHeavy =
        summary.totalDebt > 0 &&
        (summary.isOverBudget || summary.totalDebt >= summary.savings * 0.8);

    if (isDebtHeavy) {
      return ConsultantMode.debtRecovery;
    }
    if (isSavingsGoal) {
      return ConsultantMode.saving;
    }
    return ConsultantMode.balanced;
  }

  String toneLabelFor(FinancialSummary? summary) {
    return switch (modeFor(summary)) {
      ConsultantMode.debtRecovery => 'supportive-firm',
      ConsultantMode.saving => 'celebratory',
      ConsultantMode.balanced => 'steady-coach',
    };
  }

  String modeTitleFor(FinancialSummary? summary) {
    return switch (modeFor(summary)) {
      ConsultantMode.debtRecovery => 'Debt Recovery Coach',
      ConsultantMode.saving => 'Savings Sprint',
      ConsultantMode.balanced => 'Daily Money Coach',
    };
  }

  String modeSubtitleFor(FinancialSummary? summary) {
    return switch (modeFor(summary)) {
      ConsultantMode.debtRecovery =>
        'Firm support, smaller risks, cleaner cash flow.',
      ConsultantMode.saving =>
        'Momentum is building. Let\'s protect it and keep stacking wins.',
      ConsultantMode.balanced =>
        'Quick guidance, better habits, less guesswork.',
    };
  }

  List<String> buildContextChips(FinancialSummary? summary) {
    if (summary == null) {
      return const ['Context syncing...', 'Goal memory warming up'];
    }

    final chips = <String>[
      'Goal: ${_shortGoal(summary.goalDescription)}',
      'Rent due in ${_daysUntilRentDue()} days',
      'Budget left: RM${summary.budgetRemaining.toStringAsFixed(0)}',
    ];

    final remainingToGoal = _remainingGoalAmount(summary);
    if (remainingToGoal != null) {
      chips.add('RM${remainingToGoal.toStringAsFixed(0)} to goal');
    }

    if (hasMemory) {
      chips.add('Memory: ${messages.length ~/ 2} prior exchanges');
    }

    return chips;
  }

  String buildProactiveHook(FinancialSummary? summary) {
    final name = userFirstName;
    if (summary == null) {
      return 'Hey $name, want a quick money check-in before your next spend?';
    }

    final remainingToGoal = _remainingGoalAmount(summary);
    switch (modeFor(summary)) {
      case ConsultantMode.saving:
        final gap = remainingToGoal?.toStringAsFixed(0) ?? '0';
        return 'Hey $name, you\'re RM$gap away from ${_goalFocus(summary.goalDescription)}. '
            'Want to trim one impulse buy today?';
      case ConsultantMode.debtRecovery:
        return 'Hey $name, debt payoff works best when we protect cash flow early. '
            'Want me to flag one spend to avoid today?';
      case ConsultantMode.balanced:
        return 'Hey $name, your budget still has room. Want a quick plan for the rest of the week?';
    }
  }

  String buildSuggestedPrompt(FinancialSummary? summary) {
    return switch (modeFor(summary)) {
      ConsultantMode.saving => 'How can I reach my goal faster this week?',
      ConsultantMode.debtRecovery => 'What should I avoid spending on today?',
      ConsultantMode.balanced => 'Give me a quick financial check-in.',
    };
  }

  @override
  void dispose() {
    unawaited(_recordingSubscription?.cancel());
    unawaited(_voiceSubscription?.cancel());
    unawaited(_voiceSession?.close());
    unawaited(_audioPlayer.dispose());
    _audioRecorder.dispose();
    super.dispose();
  }

  Future<void> _ensureUserId() async {
    _userId ??= await _resolveUserId();
  }

  Future<String> _resolveUserId() async {
    final profile = await _userService.getProfile();
    _profile = profile;
    return profile.email.toLowerCase();
  }

  Future<UserProfile?> _safeProfile() async {
    try {
      return await _userService.getProfile();
    } catch (_) {
      return null;
    }
  }

  Future<void> _ensureVoiceSession() async {
    if (_voiceSession != null) {
      return;
    }

    _voiceSession = _chatService.connectVoiceSession(userId: _userId!);
    _voiceSubscription = _voiceSession!.events.listen(_handleVoiceEvent);
    _voiceStatus = 'Voice connected';
  }

  Future<void> _handleVoiceEvent(VoiceServerEvent event) async {
    switch (event.type) {
      case VoiceServerEventType.transcript:
        final transcript = event.transcript?.trim();
        if (transcript == null || transcript.isEmpty) {
          return;
        }
        _messages.add(
          ChatMessage(
            id: 'voice-user-${DateTime.now().millisecondsSinceEpoch}',
            role: MessageRole.user,
            content: transcript,
          ),
        );
        _voiceStatus = 'Agent is replying...';
        notifyListeners();
        break;
      case VoiceServerEventType.response:
        final text = event.text?.trim();
        if (text != null && text.isNotEmpty) {
          _messages.add(
            ChatMessage(
              id: 'voice-assistant-${DateTime.now().millisecondsSinceEpoch}',
              role: MessageRole.assistant,
              content: text,
            ),
          );
        }
        if (event.audioBytes != null) {
          await _audioPlayer.play(BytesSource(event.audioBytes!));
        }
        _voiceStatus = 'Voice ready';
        notifyListeners();
        break;
      case VoiceServerEventType.error:
        _error = event.errorMessage ?? 'Voice session failed.';
        _voiceStatus = 'Voice unavailable';
        notifyListeners();
        break;
      case VoiceServerEventType.disconnected:
        _voiceStatus = 'Voice disconnected';
        _voiceSession = null;
        await _voiceSubscription?.cancel();
        _voiceSubscription = null;
        notifyListeners();
        break;
    }
  }

  ChatMessage _buildWelcomeMessage() {
    final greeting = switch (_profile?.aiPersonality) {
      'strict' => 'I\'m here to keep you focused.',
      'motivational' => 'Let\'s turn your financial plan into momentum.',
      _ => 'You can chat with me by text or voice whenever you need help.',
    };

    return ChatMessage(
      id: 'welcome',
      role: MessageRole.assistant,
      content: 'Hi $userFirstName, I\'m your AI financial consultant. $greeting',
    );
  }

  String _shortGoal(String goal) {
    final normalized = goal.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.length <= 28) {
      return normalized;
    }
    return '${normalized.substring(0, 28)}...';
  }

  int _daysUntilRentDue() {
    final now = DateTime.now();
    var dueDate = DateTime(now.year, now.month, 13);
    if (!dueDate.isAfter(now)) {
      dueDate = DateTime(now.year, now.month + 1, 13);
    }
    return dueDate.difference(DateTime(now.year, now.month, now.day)).inDays;
  }

  double? _remainingGoalAmount(FinancialSummary summary) {
    final match = RegExp(r'RM\s?([\d,]+(?:\.\d+)?)', caseSensitive: false)
        .firstMatch(summary.goalDescription);
    if (match == null) {
      return null;
    }

    final target = double.tryParse(match.group(1)!.replaceAll(',', ''));
    if (target == null) {
      return null;
    }
    return (target - summary.savings).clamp(0, double.infinity);
  }

  String _goalFocus(String goal) {
    final lowered = goal.toLowerCase();
    if (lowered.contains('laptop')) {
      return 'your laptop fund';
    }
    if (lowered.contains('emergency')) {
      return 'your emergency fund';
    }
    return 'your goal';
  }
}
