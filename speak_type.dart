import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class SpeakTypeScreen extends StatefulWidget {
  final String? loadedChatName;
  final List<dynamic>? loadedMessages;

  const SpeakTypeScreen({
    super.key,
    this.loadedChatName,
    this.loadedMessages,
  });

  @override
  State<SpeakTypeScreen> createState() => _SpeakTypeScreenState();
}

class _SpeakTypeScreenState extends State<SpeakTypeScreen> {
  static const Color brandYellow = Color(0xFFFFD400);
  static const MethodChannel _channel = MethodChannel('vosk_channel');

  final TextEditingController messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final User? currentUser = FirebaseAuth.instance.currentUser;

  List<Map<String, dynamic>> chatMessages = [];
  String? currentChatPersonName;

  bool isListening = false;

  // -------- VIDEO --------
  VideoPlayerController? videoController;
  List<String> videoQueue = [];
  int currentVideoIndex = 0;
  bool isLooping = true;

  @override
  void initState() {
    super.initState();

    if (widget.loadedChatName != null) {
      currentChatPersonName = widget.loadedChatName;
      if (widget.loadedMessages != null) {
        chatMessages = List<Map<String, dynamic>>.from(
          widget.loadedMessages!.map((e) => Map<String, dynamic>.from(e)),
        );
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    }

    _channel.setMethodCallHandler((call) async {
      if (call.method == "onPartialResult" ||
          call.method == "onFinalResult") {
        final text = _extractText(call.arguments);
        if (text.isNotEmpty) {
          setState(() {
            messageController.text = text;
            messageController.selection = TextSelection.fromPosition(
              TextPosition(offset: messageController.text.length),
            );
          });
        }
      }
    });
  }

  // ---------- VOSK ----------
  String _extractText(dynamic jsonString) {
    if (jsonString == null) return "";
    final textMatch =
    RegExp(r'"text"\s*:\s*"([^"]*)"').firstMatch(jsonString);
    if (textMatch != null) return textMatch.group(1) ?? "";

    final partialMatch =
    RegExp(r'"partial"\s*:\s*"([^"]*)"').firstMatch(jsonString);
    if (partialMatch != null) return partialMatch.group(1) ?? "";

    return "";
  }

  void _startListening() async {
    setState(() => isListening = true);
    await _channel.invokeMethod("startListening");
  }

  void _stopListening() async {
    setState(() => isListening = false);
    await _channel.invokeMethod("stopListening");
  }

  // ---------- SEND ----------
  void _sendMessage() async {
    final text = messageController.text.trim();
    if (text.isEmpty) return;

    if (currentChatPersonName == null) {
      _showNamePopup();
      return;
    }

    await _saveMessageToFirebase(text);
    messageController.clear();

    await _prepareVideoQueue(text);
    _playVideoLoop();
  }

  // ---------- VIDEO ----------
  Future<void> _prepareVideoQueue(String text) async {
    videoQueue.clear();
    final words = text.toLowerCase().split(' ');

    for (final word in words) {
      final path = 'assets/videos/$word.mp4';
      try {
        await rootBundle.load(path);
        videoQueue.add(word);
      } catch (_) {}
    }
    currentVideoIndex = 0;
  }

  Future<void> _playVideoLoop() async {
    if (videoQueue.isEmpty) return;

    final word = videoQueue[currentVideoIndex];
    final path = 'assets/videos/$word.mp4';

    await videoController?.dispose();
    videoController = VideoPlayerController.asset(path);
    await videoController!.initialize();

    setState(() {});
    videoController!.play();

    videoController!.addListener(() async {
      if (videoController!.value.position >=
          videoController!.value.duration) {
        currentVideoIndex++;
        if (currentVideoIndex >= videoQueue.length) {
          if (isLooping) {
            currentVideoIndex = 0;
          } else {
            return;
          }
        }
        await _playVideoLoop();
      }
    });
  }

  // ---------- FIREBASE ----------
  Future<void> _saveMessageToFirebase(String text) async {
    if (currentUser == null || currentChatPersonName == null) return;

    final msg = {
      'text': text,
      'isMe': true,
      'timestamp': DateTime.now().toIso8601String(),
    };

    setState(() => chatMessages.add(msg));
    _scrollToBottom();

    final docRef = FirebaseFirestore.instance
        .collection('personal_chats')
        .doc('${currentUser!.uid}_$currentChatPersonName');

    await docRef.set({
      'userId': currentUser!.uid,
      'chatName': currentChatPersonName,
      'lastUpdated': FieldValue.serverTimestamp(),
      'messages': FieldValue.arrayUnion([msg]),
    }, SetOptions(merge: true));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ---------- UI ----------
  void _showNamePopup() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Start Chat"),
        content: TextField(controller: controller),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                currentChatPersonName = controller.text.trim();
              });
              Navigator.pop(context);
            },
            child: const Text("OK"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: brandYellow,
        title: const Text("Speak or Type",
            style: TextStyle(color: Colors.black)),
      ),
      body: Column(
        children: [
          // VIDEO
          Container(
            height: 220,
            color: Colors.black12,
            child: videoController != null &&
                videoController!.value.isInitialized
                ? AspectRatio(
              aspectRatio: videoController!.value.aspectRatio,
              child: VideoPlayer(videoController!),
            )
                : const Center(child: Text("Video will play here")),
          ),

          // CHAT
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              itemCount: chatMessages.length,
              itemBuilder: (_, i) {
                final msg = chatMessages[i];
                final time = DateFormat('HH:mm')
                    .format(DateTime.parse(msg['timestamp']));
                return ListTile(
                  title: Text(msg['text']),
                  subtitle: Text(time),
                );
              },
            ),
          ),

          // INPUT
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(controller: messageController),
                ),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: _sendMessage,
                ),
                IconButton(
                  icon: Icon(isListening ? Icons.stop : Icons.mic),
                  onPressed: () =>
                  isListening ? _stopListening() : _startListening(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    videoController?.dispose();
    messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
