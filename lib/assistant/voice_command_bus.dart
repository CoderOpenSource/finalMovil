// lib/assistant/voice_command_bus.dart
import 'dart:async';

class VoiceCommand {
  final String text;
  VoiceCommand(this.text);
}

// 🔊 Stream global, tipo window.addEventListener('voice:command', ...)
final _voiceCommandCtrl = StreamController<VoiceCommand>.broadcast();

Stream<VoiceCommand> get voiceCommandsStream => _voiceCommandCtrl.stream;

void emitVoiceCommand(String text) {
  if (text.trim().isEmpty) return;
  _voiceCommandCtrl.add(VoiceCommand(text.trim()));
}
