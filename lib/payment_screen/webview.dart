import 'dart:async';
import 'package:flutter/material.dart';
import 'package:poolpal/common_code/colore_screen.dart';
import 'package:poolpal/utills/app_fonts.dart';
 
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

class PaymentWebVIew extends StatefulWidget {
  final String initialUrl;
  final FutureOr<NavigationDecision> Function(NavigationRequest request) navigationDelegate;
  const PaymentWebVIew({super.key, required this.initialUrl, required this.navigationDelegate});

  @override
  State<PaymentWebVIew> createState() => _PaymentWebVIewState();
}

class _PaymentWebVIewState extends State<PaymentWebVIew> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();

    late final PlatformWebViewControllerCreationParams params;
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      );
    } else {
      params = const PlatformWebViewControllerCreationParams();
    }

    final WebViewController controller = WebViewController.fromPlatformCreationParams(params);

    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: widget.navigationDelegate,
        ),
      )
      ..addJavaScriptChannel(
        'Toaster',
        onMessageReceived: (JavaScriptMessage message) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message.message,
                  style: TextStyle(color: toastSnackbarTextColor)),
              backgroundColor: toastSnackbarBackgroundColor,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
          );
        },
      )

      ..loadRequest(Uri.parse(widget.initialUrl));
    print("URL------- ${widget.initialUrl}");
    if (controller.platform is AndroidWebViewController) {
      AndroidWebViewController.enableDebugging(true);
      (controller.platform as AndroidWebViewController)
          .setMediaPlaybackRequiresUserGesture(false);
    }

    _controller = controller;

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: WebViewWidget(controller: _controller),
      ),
    );
  }
}


