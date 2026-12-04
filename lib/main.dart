import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:translator/translator.dart';

void main() {
  runApp(const LooctabApp());
}

class LooctabApp extends StatelessWidget {
  const LooctabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Looctab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const OfflineAssistantTab(),
    const TranslationChatTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Looctab AI', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (int index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.smart_toy_outlined),
            selectedIcon: Icon(Icons.smart_toy),
            label: 'Offline AI',
          ),
          NavigationDestination(
            icon: Icon(Icons.translate_outlined),
            selectedIcon: Icon(Icons.translate),
            label: 'Live Chat',
          ),
        ],
      ),
    );
  }
}

// 1. Offline AI Assistant Feature
class OfflineAssistantTab extends StatefulWidget {
  const OfflineAssistantTab({super.key});

  @override
  State<OfflineAssistantTab> createState() => _OfflineAssistantTabState();
}

class _OfflineAssistantTabState extends State<OfflineAssistantTab> {
  final TextEditingController _commandController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final stt.SpeechToText _speech = stt.SpeechToText();
  String _statusText = 'Command likhein ya Mic dabakar bolein:\n(e.g., "Open Selfie Camera", "Open Gallery", "Set Alarm", "Set Timer")';
  bool _isListening = false;

  Future<void> _executeCommand(String rawCommand) async {
    final cmd = rawCommand.toLowerCase().trim();
    if (cmd.isEmpty) return;

    if (cmd.contains('camera') || cmd.contains('selfie')) {
      setState(() => _statusText = 'Opening Selfie Camera...');
      await _picker.pickImage(source: ImageSource.camera, preferredCameraDevice: CameraDevice.front);
    } else if (cmd.contains('gallery') || cmd.contains('photo') || cmd.contains('album')) {
      setState(() => _statusText = 'Opening Photo Gallery...');
      await _picker.pickImage(source: ImageSource.gallery);
    } else if (cmd.contains('alarm')) {
      setState(() => _statusText = 'Opening Clock / Alarm...');
      final Uri alarmUri = Uri.parse('content://com.android.deskclock/alarm');
      if (!await launchUrl(alarmUri)) {
        setState(() => _statusText = 'Alarm command triggered! Please check your Clock app.');
      }
    } else if (cmd.contains('timer') || cmd.contains('reminder')) {
      setState(() => _statusText = 'Starting 1-Minute Reminder Timer...');
      Future.delayed(const Duration(minutes: 1), () {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Time Up! Your Looctab Timer finished.')),
          );
        }
      });
    } else {
      setState(() => _statusText = 'Unknown command: "$rawCommand"\nTry: Camera, Gallery, Alarm, or Timer.');
    }
  }

  void _listenVoice() async {
    if (!_isListening) {
      bool available = await _speech.initialize();
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(onResult: (val) {
          setState(() {
            _commandController.text = val.recognizedWords;
          });
          if (val.finalResult) {
            setState(() => _isListening = false);
            _executeCommand(val.recognizedWords);
          }
        });
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.deepPurple.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(_statusText, style: const TextStyle(fontSize: 16)),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _commandController,
                  decoration: const InputDecoration(
                    hintText: 'Type command (Camera, Gallery, Timer)...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _listenVoice,
                icon: Icon(_isListening ? Icons.mic : Icons.mic_none),
                tooltip: 'Voice Command',
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _executeCommand(_commandController.text),
              icon: const Icon(Icons.send),
              label: const Text('Run Offline Assistant'),
            ),
          ),
        ],
      ),
    );
  }
}

// 2. Real-Time Language Translation Chat Feature
class TranslationChatTab extends StatefulWidget {
  const TranslationChatTab({super.key});

  @override
  State<TranslationChatTab> createState() => _TranslationChatTabState();
}

class _TranslationChatTabState extends State<TranslationChatTab> {
  final TextEditingController _msgController = TextEditingController();
  final GoogleTranslator _translator = GoogleTranslator();
  final List<Map<String, String>> _messages = [];
  String _targetLang = 'en';

  final Map<String, String> _languages = {
    'English': 'en',
    'Hindi': 'hi',
    'Arabic': 'ar',
    'Spanish': 'es',
    'French': 'fr',
  };

  Future<void> _sendMessage() async {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;
    _msgController.clear();

    setState(() {
      _messages.add({'original': text, 'translated': 'Translating...'});
    });

    final int idx = _messages.length - 1;
    try {
      var translation = await _translator.translate(text, to: _targetLang);
      setState(() {
        _messages[idx]['translated'] = translation.text;
      });
    } catch (e) {
      setState(() {
        _messages[idx]['translated'] = 'Translation error (Check Internet)';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Translate to:', style: TextStyle(fontWeight: FontWeight.bold)),
              DropdownButton<String>(
                value: _targetLang,
                items: _languages.entries.map((entry) {
                  return DropdownMenuItem<String>(
                    value: entry.value,
                    child: Text(entry.key),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _targetLang = val);
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final msg = _messages[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('You: ${msg['original']}', style: const TextStyle(color: Colors.grey)),
                      const SizedBox(height: 4),
                      Text(
                        msg['translated']!,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.deepPurple),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _msgController,
                  decoration: const InputDecoration(
                    hintText: 'Apni bhasha me message likhein...',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sendMessage,
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
