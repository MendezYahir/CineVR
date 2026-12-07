import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:audioplayers/audioplayers.dart';

class VRWebView extends StatefulWidget {
  final bool soundEnabled;

  const VRWebView({super.key, required this.soundEnabled});

  @override
  State<VRWebView> createState() => _VRWebViewState();
}

class _VRWebViewState extends State<VRWebView> {
  late final WebViewController controller;
  bool isLoading = true;
  StreamSubscription? _orientationSubscription;
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _initWebView();
  }

  Future<void> _initWebView() async {
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF000000))
      ..addJavaScriptChannel(
        'FlutterBridge',
        onMessageReceived: (message) {
          debugPrint('Mensaje desde JS: ${message.message}');
          
          if (message.message == 'scene_loaded' && widget.soundEnabled) {
            _playAudio();
          }
        },
      );

    await controller.loadFlutterAsset('assets/web/index.html');
    await Future.delayed(const Duration(milliseconds: 800));

    await controller.runJavaScript(
      'if(window.startScene){ startScene({ stereo: true, sound: ${widget.soundEnabled} }); }',
    );

    _startGyroscope();

    setState(() {
      isLoading = false;
    });
  }

  Future<void> _playAudio() async {
    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.loop); 
      await _audioPlayer.setVolume(0.8);
      await _audioPlayer.play(AssetSource('web/sounds/maxwell.mp3'));
      debugPrint('Audio iniciado correctamente');
    } catch (e) {
      debugPrint('Error al reproducir audio: $e');
    }
  }

  void _startGyroscope() {
    _orientationSubscription = accelerometerEventStream().listen((AccelerometerEvent event) {
      controller.runJavaScript(
        'if(window.updateOrientation){ updateOrientation(${event.x}, ${event.y}, ${event.z}); }',
      );
    });
  }

  @override
  void dispose() {
    _orientationSubscription?.cancel();
    _audioPlayer.stop();
    _audioPlayer.dispose();

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          if (!isLoading) WebViewWidget(controller: controller),
          if (isLoading)
            const Center(
              child: CircularProgressIndicator(color: Colors.purple),
            ),
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Modo Cardboard',
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}