import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'home_screen.dart'; // Update this import with your actual file

class FaceRegisterScreen extends StatefulWidget {
  final String uid;
  final String phoneNumber;
  final Function(String facialId)? onFaceRegistered;

  const FaceRegisterScreen({
    required this.uid,
    required this.phoneNumber,
    this.onFaceRegistered,
    Key? key,
  }) : super(key: key);

  @override
  State<FaceRegisterScreen> createState() => _FaceRegisterScreenState();
}

class _FaceRegisterScreenState extends State<FaceRegisterScreen> {
  late InAppWebViewController webViewController;
  bool _isRegistering = false;
  bool _alreadyNavigated = false;

  @override
  void initState() {
    super.initState();
    _requestCameraPermission();
  }

  Future<void> _requestCameraPermission() async {
    final status = await Permission.camera.request();
    if (status.isGranted) {
      print("Camera permission granted.");
    } else {
      print("Camera permission denied.");
    }
  }

  Future<void> _saveUserToFirestore(String facialId) async {
    await FirebaseFirestore.instance.collection('users').doc(widget.uid).update({
      'facialId': facialId
    });
  }


  void _onFacialIdReceived(String facialId) async {
    if (_alreadyNavigated) return;
    _alreadyNavigated = true;

    setState(() {
      _isRegistering = true;
    });

    try {
      await _saveUserToFirestore(facialId);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => HomeScreen(), // Replace with your screen
          ),
        );
      }
    } catch (e) {
      print("Error saving to Firestore: $e");
      setState(() {
        _isRegistering = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          InAppWebView(
            initialUrlRequest: URLRequest(
              url: WebUri("https://faceio-enroll.netlify.app/"),
            ),
            initialSettings: InAppWebViewSettings(
              javaScriptEnabled: true,
              mediaPlaybackRequiresUserGesture: false,
              allowsInlineMediaPlayback: true,
              supportZoom: false,
              disableContextMenu: true,
              verticalScrollBarEnabled: false,
              horizontalScrollBarEnabled: false,
              userAgent: "FacePeApp",
            ),
            onWebViewCreated: (controller) {
              webViewController = controller;

              controller.addJavaScriptHandler(
                handlerName: 'onFaceRegistered',
                callback: (args) {
                  if (args.isNotEmpty && args[0] is String) {
                    final facialId = args[0];
                    _onFacialIdReceived(facialId);
                  }
                },
              );
            },
            onPermissionRequest: (controller, request) async {
              return PermissionResponse(
                resources: request.resources,
                action: PermissionResponseAction.GRANT,
              );
            },
          ),
          if (_isRegistering)
            Container(
              color: Colors.black.withOpacity(0.6),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      "Registering your face...",
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
