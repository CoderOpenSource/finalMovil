// lib/widgets/virtual_assistant.dart
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../assistant/assistant_command_handler.dart';
import '../assistant/voice_command_bus.dart' as voicebus;


class VirtualAssistant extends StatefulWidget {
  final GoToTab? goToTab;
  final NavigateTo? navigateTo;
  final ShowAssistantToast? showToast;

  const VirtualAssistant({
    super.key,
    this.goToTab,
    this.navigateTo,
    this.showToast,
  });

  @override
  State<VirtualAssistant> createState() => _VirtualAssistantState();
}

class _VirtualAssistantState extends State<VirtualAssistant>
    with SingleTickerProviderStateMixin {
  bool _open = false;
  bool _typing = false;
  bool _hasNewMessage = false;

  final TextEditingController _inputCtrl = TextEditingController();
  final List<_ChatMessage> _messages = [];

  late final AnimationController _animCtrl;
  late final Animation<double> _scaleAnim;

  final _random = Random();

  // ====== STT ======
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _speechAvailable = false;
  bool _isListening = false;
  String _spokenText = '';

  final List<String> _autoTips = const [
    '¿Te ayudo a encontrar una oferta?',
    'Puedo llevarte al carrito o al inicio 🛒',
    'Prueba con: "Ver ofertas" o "Ir a pagar".',
    'También puedo buscar productos por nombre 😉',
  ];

  @override
  void initState() {
    super.initState();

    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _scaleAnim =
        CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutBack);

    _initSpeech();

    _addBotMessage('¡Hola! Soy tu asistente SmartCart 🤖');
    _addBotMessage(
      'Pídeme cosas como: "Ver carrito", "Ver ofertas" o "Buscar celulares Samsung".',
    );
  }

  Future<void> _initSpeech() async {
    try {
      final available = await _speech.initialize(
        debugLogging: false,
        onStatus: (s) => debugPrint('speech status: $s'),
        onError: (e) => debugPrint('speech error: $e'),
      );
      if (!mounted) return;
      setState(() => _speechAvailable = available);
    } catch (e) {
      debugPrint('speech init exception: $e');
      if (!mounted) return;
      setState(() => _speechAvailable = false);
    }
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _animCtrl.dispose();
    _speech.stop();
    super.dispose();
  }

  void _toggleOpen() {
    setState(() {
      _open = !_open;
      if (_open) {
        _hasNewMessage = false;
        _animCtrl.forward();
      } else {
        _animCtrl.reverse();
      }
    });

    if (_open) _sendRandomTip();
  }

  void _sendRandomTip() {
    final tip = _autoTips[_random.nextInt(_autoTips.length)];
    _simulateBotResponse(tip, delay: const Duration(milliseconds: 600));
  }

  void _addUserMessage(String text) {
    if (text.trim().isEmpty) return;
    setState(() {
      _messages.add(_ChatMessage(text.trim(), fromBot: false));
    });
  }

  void _addBotMessage(String text) {
    setState(() {
      _messages.add(_ChatMessage(text, fromBot: true));
      if (!_open) _hasNewMessage = true;
    });
  }

  void _simulateBotResponse(
    String text, {
    Duration delay = const Duration(milliseconds: 600),
  }) {
    setState(() => _typing = true);
    Timer(delay, () {
      if (!mounted) return;
      setState(() => _typing = false);
      _addBotMessage(text);
    });
  }

  // ====== STT ======
  Future<void> _toggleListening() async {
    if (!_speechAvailable) {
      widget.showToast?.call(
        'Reconocimiento de voz no disponible en este dispositivo.',
      );
      return;
    }

    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }

    setState(() {
      _spokenText = '';
      _isListening = true;
    });

    await _speech.listen(
      localeId: 'es_ES', // o es_BO si lo tienes instalado
      onResult: (res) {
        setState(() {
          _spokenText = res.recognizedWords;
          _inputCtrl.text = _spokenText;
        });

        // cuando termina automáticamente ejecuta el comando
        if (res.finalResult) {
          _handleSend(fromVoice: true);
        }
      },
    );
  }

  // ====== Enviar comando (texto o voz) ======
  void _handleSend({bool fromVoice = false}) {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;

    _addUserMessage(text);
    _inputCtrl.clear();

    // 🔊 Si viene de voz, lo mandamos al bus global
    if (fromVoice) {
      voicebus.emitVoiceCommand(text);

    }

    // Procesar comando con el handler (home, productos, checkout, etc.)
    final response = handleAssistantCommand(
      text,
      goToTab: widget.goToTab,
      navigateTo: widget.navigateTo,
      showToast: widget.showToast,
    );

    if (response != null) {
      _simulateBotResponse(response);
    } else {
      _simulateBotResponse(
        'He recibido tu comando, pero aún no sé qué hacer con él 😅.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const bgPanel = Color(0xFF050816);
    const bgBubbleBot = Color(0xFF111827);
    const bgBubbleUser = Color(0xFF00C2FF);
    const cyan = Color(0xFF00C2FF);

    // MUY IMPORTANTE: esto evita el error de layout (SizedBox.expand)
    return SizedBox.expand(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // ===== Panel de chat flotante =====
          Positioned(
            right: 16,
            bottom: 90,
            child: AnimatedBuilder(
              animation: _animCtrl,
              builder: (_, __) {
                if (!_open || _animCtrl.value == 0) {
                  return const SizedBox.shrink();
                }
                return Opacity(
                  opacity: _animCtrl.value,
                  child: ScaleTransition(
                    scale: _scaleAnim,
                    alignment: Alignment.bottomRight,
                    child: Container(
                      width: MediaQuery.of(context).size.width * 0.78,
                      constraints: const BoxConstraints(maxHeight: 360),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: bgPanel.withOpacity(0.98),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white10),
                        boxShadow: const [
                          BoxShadow(
                            blurRadius: 18,
                            offset: Offset(0, 12),
                            color: Colors.black54,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Header
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: [
                                      Color(0xFF6366F1),
                                      Color(0xFF00C2FF),
                                    ],
                                  ),
                                ),
                                child: const Icon(
                                  Icons.smart_toy_rounded,
                                  size: 19,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Asistente SmartCart',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: _toggleOpen,
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),

                          // Lista de mensajes
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: ListView.builder(
                                shrinkWrap: true,
                                reverse: true,
                                itemCount:
                                    _messages.length + (_typing ? 1 : 0),
                                itemBuilder: (_, index) {
                                  if (_typing && index == 0) {
                                    return const _TypingBubble();
                                  }

                                  final msgIndex =
                                      _messages.length -
                                          1 -
                                          (index - (_typing ? 1 : 0));
                                  final msg = _messages[msgIndex];
                                  final fromBot = msg.fromBot;

                                  return Align(
                                    alignment: fromBot
                                        ? Alignment.centerLeft
                                        : Alignment.centerRight,
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(
                                          vertical: 3),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: fromBot
                                            ? bgBubbleBot
                                            : bgBubbleUser,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        msg.text,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          height: 1.25,
                                          color: fromBot
                                              ? Colors.white
                                              : bgPanel,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),

                          const SizedBox(height: 6),

                          // Input + mic + send
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _inputCtrl,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: _speechAvailable
                                        ? 'Escribe o usa el micrófono…'
                                        : 'Escribe tu comando…',
                                    hintStyle: TextStyle(
                                      color: Colors.white.withOpacity(0.45),
                                      fontSize: 12.5,
                                    ),
                                    isDense: true,
                                    contentPadding:
                                        const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    filled: true,
                                    fillColor:
                                        Colors.white.withOpacity(0.08),
                                    border: OutlineInputBorder(
                                      borderRadius:
                                          BorderRadius.circular(999),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  onSubmitted: (_) => _handleSend(),
                                ),
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                onPressed:
                                    _speechAvailable ? _toggleListening : null,
                                style: IconButton.styleFrom(
                                  backgroundColor: _isListening
                                      ? Colors.redAccent
                                      : Colors.white.withOpacity(0.1),
                                  padding: const EdgeInsets.all(8),
                                ),
                                icon: Icon(
                                  _isListening
                                      ? Icons.stop_rounded
                                      : Icons.mic_rounded,
                                  size: 18,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                onPressed: _handleSend,
                                style: IconButton.styleFrom(
                                  backgroundColor: cyan,
                                  padding: const EdgeInsets.all(8),
                                ),
                                icon: const Icon(
                                  Icons.send_rounded,
                                  size: 18,
                                  color: Colors.black,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // ===== Botón flotante del asistente =====
          Positioned(
            right: 16,
            bottom: 16,
            child: GestureDetector(
              onTap: _toggleOpen,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF6366F1),
                      Color(0xFF00C2FF),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 18,
                      spreadRadius: 1,
                      offset: const Offset(0, 10),
                      color: Colors.black.withOpacity(0.6),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(
                      Icons.smart_toy_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                    if (_hasNewMessage && !_open)
                      const Positioned(
                        top: 10,
                        right: 10,
                        child: CircleAvatar(
                          radius: 5,
                          backgroundColor: Colors.redAccent,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool fromBot;
  _ChatMessage(this.text, {required this.fromBot});
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF111827),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            _Dot(delay: 0),
            SizedBox(width: 3),
            _Dot(delay: 120),
            SizedBox(width: 3),
            _Dot(delay: 240),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatefulWidget {
  final int delay;
  const _Dot({required this.delay});

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _anim = Tween<double>(begin: 0.3, end: 1).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _ctrl.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: const CircleAvatar(
        radius: 3,
        backgroundColor: Colors.white70,
      ),
    );
  }
}
