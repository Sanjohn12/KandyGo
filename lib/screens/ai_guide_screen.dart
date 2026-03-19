import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../services/ai_service.dart';
import '../services/weather_service.dart';
import '../models/chat_message_model.dart';
import '../widgets/modern_screen_header.dart';

// Assuming customBlue and customRed are defined globally or need to be passed/imported.
// For now, I'll define them locally or use static colors to ensure compilation.
import '../constants/colors.dart';
const Color customRed = Color(0xFFD32F2F);

class AIGuideScreen extends StatefulWidget {
  final VoidCallback? onViewMap;
  const AIGuideScreen({super.key, this.onViewMap});

  @override
  State<AIGuideScreen> createState() => _AIGuideScreenState();
}

class _AIGuideScreenState extends State<AIGuideScreen> {
  final TextEditingController _controller = TextEditingController();
  final AIService _aiService = AIService();
  final WeatherService _weatherService = WeatherService();
  final List<ChatMessage> _messages = [
    ChatMessage(
      id: 'welcome',
      userId: 'ai_guide',
      userName: 'Kandy AI Guide',
      message:
          'Hello! I am your AI travel guide for Kandy. How can I assist you with your trip today?',
      timestamp: DateTime.now(),
      type: 'admin',
    ),
  ];

  bool _isLoading = false;

  Future<void> _handleSubmitted(String text) async {
    if (text.trim().isEmpty || _isLoading) return;

    final userMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: FirebaseAuth.instance.currentUser?.uid ?? 'guest',
      userName: 'You',
      message: text,
      timestamp: DateTime.now(),
      type: 'user',
    );

    setState(() {
      _messages.insert(0, userMessage);
      _isLoading = true;
    });

    _controller.clear();

    try {
      final aiResponse = await _aiService.chatQuery(text);
      _addBotResponse(aiResponse);
    } catch (e) {
      _addBotResponse(e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _addBotResponse(String text) {
    setState(() {
      _messages.insert(
        0,
        ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          userId: 'ai_guide',
          userName: 'Kandy AI Guide',
          message: text,
          timestamp: DateTime.now(),
          type: 'admin',
        ),
      );
    });
  }

  void _showPlannerDialog() {
    final hoursController = TextEditingController(text: "4 hours");
    final startController = TextEditingController(text: "Current Location");
    List<String> selectedInterests = [];
    final allInterests = [
      "Culture",
      "History",
      "Nature",
      "Food",
      "Shopping",
      "Adventure"
    ];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setDialogState) {
        return AlertDialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 24),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          title: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [customBlue, Color(0xFF1E88E5)]),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: customBlue.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 5))
                  ]
                ),
                child:
                    const Icon(Icons.auto_awesome, color: Colors.white, size: 35),
              ),
              const SizedBox(height: 16),
              const Text("AI Magic Planner",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Tell me your preferences and I'll create a Kandy plan optimized for the current weather & time.",
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(fontSize: 13, color: Colors.grey, height: 1.4),
                ),
                const SizedBox(height: 24),
                const Text("I'm interested in:",
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: allInterests.map((interest) {
                    final isSelected = selectedInterests.contains(interest);
                    return FilterChip(
                      label: Text(interest),
                      selected: isSelected,
                      onSelected: (val) {
                        setDialogState(() {
                          if (val)
                            selectedInterests.add(interest);
                          else
                            selectedInterests.remove(interest);
                        });
                      },
                      selectedColor: customBlue.withOpacity(0.2),
                      checkmarkColor: customBlue,
                      labelStyle: TextStyle(
                        color: isSelected ? customBlue : Colors.black87,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: 12,
                      ),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                _buildPlannerField(
                    hoursController, "How long do you have?", "e.g. 4 hours"),
                _buildPlannerField(
                    startController, "Starting From?", "e.g. My Hotel"),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Maybe later",
                  style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                if (selectedInterests.isEmpty) {
                  Fluttertoast.showToast(
                      msg: "Please select at least one interest!");
                  return;
                }
                Navigator.pop(context);
                _generateItinerary(
                  hoursController.text,
                  selectedInterests.join(", "),
                  startController.text,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: customBlue,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15)),
                elevation: 0,
              ),
              child: const Text("Magic Plan ✨"),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildPlannerField(
      TextEditingController controller, String label, String hint) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          floatingLabelBehavior: FloatingLabelBehavior.always,
        ),
      ),
    );
  }

  Future<void> _generateItinerary(
      String time, String interests, String start) async {
    if (time.isEmpty || interests.isEmpty || start.isEmpty) return;

    setState(() => _isLoading = true);

    // Add a placeholder message for UX
    _addBotResponse(
        "Checking weather and analyzing Kandy's pulse... Please wait.");

    try {
      // 1. Fetch Weather Context (Kandy default coordinates)
      String weatherDesc = "Clear";
      try {
        final weatherData = await _weatherService.fetchWeather(7.2906, 80.6337);
        // Basic mapping of weather codes to simplified descriptions
        if (weatherData.weatherCode >= 51 && weatherData.weatherCode <= 65) {
          weatherDesc = "Rainy";
        } else if (weatherData.weatherCode >= 71 &&
            weatherData.weatherCode <= 77) {
          weatherDesc = "Cloudy/Snowy";
        } else if (weatherData.weatherCode >= 80 &&
            weatherData.weatherCode <= 82) {
          weatherDesc = "Rain Showers";
        }
      } catch (e) {
        debugPrint("Weather fetch failed for AI: $e");
      }

      // 2. Determine Time of Day
      final hour = DateTime.now().hour;
      String timeOfDay = "Morning";
      if (hour >= 18 || hour < 5) {
        timeOfDay = "Night/Evening";
      } else if (hour >= 12 && hour < 15) {
        timeOfDay = "High Noon";
      } else if (hour >= 15 && hour < 18) {
        timeOfDay = "Afternoon";
      }

      final plan = await _aiService.generateItinerary(
        hours: time,
        interests: interests,
        startLocation: start,
        weather: weatherDesc,
        timeOfDay: timeOfDay,
      );

      // Remove placeholder and add real response
      setState(() {
        _messages.removeAt(0);
      });
      _addBotResponse(plan);
    } catch (e) {
      setState(() {
        _messages.removeAt(0);
      });
      _addBotResponse("Sorry, I couldn't generate the plan. $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ModernScreenHeader(
              title: 'AI Guide',
              subtitle: 'Ask me anything about Kandy',
              icon: Icons.psychology_rounded,
              color: customBlue,
              trailing: ElevatedButton.icon(
                onPressed: _showPlannerDialog,
                icon: const Icon(Icons.auto_awesome, size: 16),
                label: const Text("Plan Day", style: TextStyle(fontSize: 12)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: customBlue.withOpacity(0.1),
                  foregroundColor: customBlue,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                ),
              ),
            ),
            if (_isLoading)
              const LinearProgressIndicator(
                backgroundColor: Colors.transparent,
                valueColor: AlwaysStoppedAnimation<Color>(customBlue),
              ),
            Flexible(
              child: ListView.builder(
                padding: const EdgeInsets.all(16.0),
                reverse: true,
                itemCount: _messages.length,
                itemBuilder: (context, index) => _ChatMessageBubble(
                  message: _messages[index],
                  onViewMap: widget.onViewMap,
                ),
              ),
            ),
            _buildTextComposer(),
          ],
        ),
      ),
    );
  }

  Widget _buildTextComposer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 100),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(25),
              ),
              child: TextField(
                controller: _controller,
                enabled: !_isLoading,
                onSubmitted: _handleSubmitted,
                decoration: const InputDecoration(
                  hintText: 'Ask your travel question...',
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: _isLoading ? Colors.grey : customBlue,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.send_rounded),
              color: Colors.white,
              onPressed:
                  _isLoading ? null : () => _handleSubmitted(_controller.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessageBubble extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback? onViewMap;

  const _ChatMessageBubble({required this.message, this.onViewMap});

  bool _isItinerary(String text) {
    final lower = text.toLowerCase();
    return (lower.contains('itinerary') || lower.contains('plan')) &&
        (lower.contains('time') ||
            lower.contains('visit') ||
            lower.contains('kandy'));
  }

  @override
  Widget build(BuildContext context) {
    final bool isUser = message.type == 'user';
    final bool hasPlan = !isUser && _isItinerary(message.message);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser)
            CircleAvatar(
              backgroundColor: customBlue.withOpacity(0.1),
              child: const Icon(Icons.psychology_rounded,
                  color: customBlue, size: 20),
            ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isUser ? customRed : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(20),
                      topRight: const Radius.circular(20),
                      bottomLeft: Radius.circular(isUser ? 20 : 0),
                      bottomRight: Radius.circular(isUser ? 0 : 20),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: MarkdownBody(
                    data: message.message,
                    styleSheet: MarkdownStyleSheet(
                      p: TextStyle(
                        color: isUser ? Colors.white : Colors.black87,
                        fontSize: 15,
                        height: 1.4,
                      ),
                      strong: TextStyle(
                        color: isUser ? Colors.white : Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                if (hasPlan && onViewMap != null) ...[
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: onViewMap,
                    icon: const Icon(Icons.map_outlined, size: 16),
                    label: const Text("View on Map",
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: customBlue,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 10),
            CircleAvatar(
              backgroundColor: customRed.withOpacity(0.1),
              child:
                  const Icon(Icons.person_rounded, color: customRed, size: 20),
            ),
          ],
        ],
      ),
    );
  }
}
