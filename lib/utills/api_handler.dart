import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:poolpal/auth_screen/login_screen.dart';
import 'package:poolpal/common_code/config.dart';
import 'package:poolpal/common_code/theme_data.dart';
import 'package:poolpal/utills/token_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Universal API handler for consistent error handling and logging
class ApiHandler {
  static bool _isRefreshing = false;
  static bool _isHandlingDeactivation = false;

  /// Cached app version string (e.g. "1.0.4+22")
  static String? _appVersion;
  /// Cached platform string ("android" or "ios")
  static String? _platform;

  /// Load and cache version info once
  static Future<void> _ensureVersionLoaded() async {
    if (_appVersion != null) return;
    try {
      final info = await PackageInfo.fromPlatform();
      _appVersion = '${info.version}+${info.buildNumber}';
      _platform = Platform.isAndroid ? 'android' : 'ios';
    } catch (_) {
      _appVersion = 'unknown';
      _platform = 'unknown';
    }
  }

  /// Check if response message indicates account deactivation
  static bool _isDeactivatedResponse(http.Response response) {
    try {
      final data = jsonDecode(response.body);
      if (data is Map) {
        final message = (data['message'] ?? '').toString().toLowerCase();
        return message.contains('deactivat') || message.contains('account deactivated');
      }
    } catch (_) {}
    return false;
  }

  /// Handle account deactivation — clear tokens and redirect to login
  static Future<void> _handleAccountDeactivation(dynamic context) async {
    if (_isHandlingDeactivation) return;
    _isHandlingDeactivation = true;

    try {
      developer.log('🚫 Account deactivated — logging out', name: 'API');

      // Clear tokens and user data
      await TokenManager.clearTokens();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('userLogin');
      await prefs.remove('UserLogin');

      // Show alert and redirect to login
      if (context != null && context is BuildContext && context.mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Text('Account Deactivated'),
            content: const Text(
              'Your account has been deactivated. Please contact support for assistance.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Get.offAll(() => const PoolpalLoginPage());
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      } else {
        // Fallback if context is unavailable
        Get.offAll(() => const PoolpalLoginPage());
      }
    } finally {
      _isHandlingDeactivation = false;
    }
  }

  /// Handle session expiry — clear tokens and redirect to login
  static bool _isHandlingSessionExpiry = false;
  static Future<void> _handleSessionExpired(dynamic context) async {
    if (_isHandlingSessionExpiry) return;
    _isHandlingSessionExpiry = true;

    try {
      developer.log('🚫 Session expired — logging out', name: 'API');

      await TokenManager.clearTokens();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('userLogin');
      await prefs.remove('UserLogin');

      Get.offAll(() => const PoolpalLoginPage());
    } finally {
      _isHandlingSessionExpiry = false;
    }
  }

  /// Inject Authorization header and app version headers
  static Future<Map<String, String>> _withAuthHeader(
      Map<String, String>? headers) async {
    final merged = Map<String, String>.from(headers ?? {});
    if (!merged.containsKey('Authorization')) {
      final token = await TokenManager.getAccessToken();
      if (token != null && token.isNotEmpty) {
        merged['Authorization'] = 'Bearer $token';
      }
    }
    // Add app version and platform headers
    await _ensureVersionLoaded();
    merged['X-App-Version'] = _appVersion ?? 'unknown';
    merged['X-Platform'] = _platform ?? 'unknown';
    return merged;
  }

  /// Attempt to refresh the access token using the refresh token
  static Future<bool> _refreshAccessToken() async {
    if (_isRefreshing) return false;
    _isRefreshing = true;

    try {
      final refreshToken = await TokenManager.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) return false;

      developer.log('🔄 Refreshing access token...', name: 'API');

      await _ensureVersionLoaded();
      final response = await http.post(
        Uri.parse(Config.baseurl + Config.refreshToken),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'X-App-Version': _appVersion ?? 'unknown',
          'X-Platform': _platform ?? 'unknown',
        },
        body: jsonEncode({'refresh_token': refreshToken}),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body);
        if (data['access_token'] != null) {
          await TokenManager.saveTokens(
            accessToken: data['access_token'],
            refreshToken: data['refresh_token'] ?? refreshToken,
          );
          developer.log('✅ Token refreshed successfully', name: 'API');
          return true;
        }
      }

      developer.log('❌ Token refresh failed: ${response.statusCode}',
          name: 'API');
      return false;
    } catch (e) {
      developer.log('❌ Token refresh exception: $e', name: 'API');
      return false;
    } finally {
      _isRefreshing = false;
    }
  }

  /// GET request with unified error handling
  static Future<ApiResponse> get(
    String url, {
    Map<String, String>? headers,
    required dynamic context,
    bool showErrorSnackbar = true,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final authHeaders = await _withAuthHeader(headers);
    return _handleRequest(
      () => http.get(Uri.parse(url), headers: authHeaders).timeout(timeout),
      url: url,
      method: 'GET',
      context: context,
      showErrorSnackbar: showErrorSnackbar,
      originalHeaders: headers,
      timeout: timeout,
    );
  }

  /// POST request with unified error handling
  static Future<ApiResponse> post(
    String url, {
    Map<String, String>? headers,
    dynamic body,
    required dynamic context,
    bool showErrorSnackbar = true,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final authHeaders = await _withAuthHeader(headers);
    return _handleRequest(
      () => http.post(
        Uri.parse(url),
        headers: authHeaders,
        body: body,
      ).timeout(timeout),
      url: url,
      method: 'POST',
      body: body,
      context: context,
      showErrorSnackbar: showErrorSnackbar,
      originalHeaders: headers,
      timeout: timeout,
    );
  }

  /// Multipart request for file uploads (increased timeout for images)
  static Future<ApiResponse> multipart(
    String url,
    String method, {
    Map<String, String>? headers,
    Map<String, String>? fields,
    Map<String, String>? files,
    required dynamic context,
    bool showErrorSnackbar = true,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final endpoint = _getEndpointName(url);

    try {
      developer.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━', name: 'API');
      developer.log('📤 MULTIPART $method: $endpoint', name: 'API');
      developer.log('URL: $url', name: 'API');
      if (fields != null) {
        developer.log('Fields: $fields', name: 'API');
      }
      if (files != null) {
        developer.log('Files: ${files.keys.toList()}', name: 'API');
      }

      var request = http.MultipartRequest(method, Uri.parse(url));

      final authHeaders = await _withAuthHeader(headers);
      request.headers.addAll(authHeaders);
      if (fields != null) request.fields.addAll(fields);
      if (files != null) {
        for (var entry in files.entries) {
          request.files.add(
            await http.MultipartFile.fromPath(entry.key, entry.value),
          );
        }
      }

      final streamedResponse = await request.send().timeout(timeout);
      final response = await http.Response.fromStream(streamedResponse);

      developer.log('📥 $endpoint - Status: ${response.statusCode}', name: 'API');
      _logJson('📦 Response', response.body);

      return _processResponse(
        response,
        url: url,
        method: method,
        endpoint: endpoint,
        context: context,
        showErrorSnackbar: showErrorSnackbar,
      );
    } catch (e, stackTrace) {
      developer.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━', name: 'API');
      developer.log('💥 MULTIPART EXCEPTION - $endpoint', name: 'API');
      developer.log('Method: $method', name: 'API');
      developer.log('URL: $url', name: 'API');
      if (fields != null) {
        developer.log('Fields: $fields', name: 'API');
      }
      if (files != null) {
        developer.log('Files: ${files.keys.toList()}', name: 'API');
      }
      developer.log('Error: ${e.toString()}', name: 'API');
      developer.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━', name: 'API');

      if (showErrorSnackbar) {
        snackBar(
          context: context,
          text: _getUserFriendlyError(e.toString()),
        );
      }

      return ApiResponse(
        success: false,
        statusCode: 0,
        message: _getUserFriendlyError(e.toString()),
      );
    }
  }

  /// Core request handler
  static Future<ApiResponse> _handleRequest(
    Future<http.Response> Function() request, {
    required String url,
    required String method,
    dynamic body,
    required dynamic context,
    required bool showErrorSnackbar,
    Map<String, String>? originalHeaders,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    // Extract endpoint name from URL for better logging
    final endpoint = _getEndpointName(url);

    try {
      developer.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━', name: 'API');
      developer.log('📤 $method: $endpoint', name: 'API');
      developer.log('URL: $url', name: 'API');
      if (body != null) {
        developer.log('Body: $body', name: 'API');
      }

      final response = await request();

      developer.log('📥 $endpoint - Status: ${response.statusCode}', name: 'API');
      _logJson('📦 Response', response.body);

      // Handle 401 — check deactivation first, then attempt token refresh
      if (response.statusCode == 401) {
        if (_isDeactivatedResponse(response)) {
          await _handleAccountDeactivation(context);
          return ApiResponse(
            success: false,
            statusCode: 401,
            message: 'Account Deactivated',
            rawBody: response.body,
          );
        }

        developer.log('🔄 Got 401, attempting token refresh...', name: 'API');
        final refreshed = await _refreshAccessToken();
        if (refreshed) {
          // Retry the request with new token
          final retryHeaders = await _withAuthHeader(originalHeaders);
          final Future<http.Response> Function() retryRequest;
          if (method == 'GET') {
            retryRequest = () =>
                http.get(Uri.parse(url), headers: retryHeaders).timeout(timeout);
          } else {
            retryRequest = () => http
                .post(Uri.parse(url), headers: retryHeaders, body: body)
                .timeout(timeout);
          }

          final retryResponse = await retryRequest();
          developer.log(
              '📥 RETRY $endpoint - Status: ${retryResponse.statusCode}',
              name: 'API');

          return _processResponse(
            retryResponse,
            url: url,
            method: method,
            endpoint: endpoint,
            context: context,
            showErrorSnackbar: showErrorSnackbar,
          );
        } else {
          // Token refresh failed — session expired, redirect to login
          developer.log('🚫 Token refresh failed — redirecting to login',
              name: 'API');
          await _handleSessionExpired(context);
          return ApiResponse(
            success: false,
            statusCode: 401,
            message: 'Session expired. Please login again.',
            rawBody: response.body,
          );
        }
      }

      // Handle 403 — check for account deactivation
      if (response.statusCode == 403 && _isDeactivatedResponse(response)) {
        await _handleAccountDeactivation(context);
        return ApiResponse(
          success: false,
          statusCode: 403,
          message: 'Your account has been deactivated. Please contact support.',
          rawBody: response.body,
        );
      }

      return _processResponse(
        response,
        url: url,
        method: method,
        endpoint: endpoint,
        context: context,
        showErrorSnackbar: showErrorSnackbar,
      );
    } catch (e, stackTrace) {
      developer.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━', name: 'API');
      developer.log('💥 EXCEPTION - $endpoint', name: 'API');
      developer.log('Method: $method', name: 'API');
      developer.log('URL: $url', name: 'API');
      if (body != null) {
        developer.log('Body: $body', name: 'API');
      }
      developer.log('Error: ${e.toString()}', name: 'API');
      developer.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━', name: 'API');

      if (showErrorSnackbar) {
        snackBar(
          context: context,
          text: _getUserFriendlyError(e.toString()),
        );
      }

      return ApiResponse(
        success: false,
        statusCode: 0,
        message: _getUserFriendlyError(e.toString()),
      );
    }
  }

  /// Extract endpoint name from URL for cleaner logs
  static String _getEndpointName(String url) {
    try {
      final uri = Uri.parse(url);
      final path = uri.path;
      // Get the last segment of the path
      final segments = path.split('/').where((s) => s.isNotEmpty).toList();
      return segments.isNotEmpty ? segments.last : 'unknown';
    } catch (e) {
      return 'unknown';
    }
  }

  /// Pretty-print JSON to the log in chunks so nothing is truncated.
  static void _logJson(String label, String rawBody, {String name = 'API'}) {
    String pretty;
    try {
      final decoded = jsonDecode(rawBody);
      pretty = const JsonEncoder.withIndent('  ').convert(decoded);
    } catch (_) {
      pretty = rawBody;
    }
    developer.log('$label (${pretty.length} chars):', name: name);
    const chunkSize = 800;
    for (int i = 0; i < pretty.length; i += chunkSize) {
      developer.log(pretty.substring(i, i + chunkSize > pretty.length ? pretty.length : i + chunkSize), name: name);
    }
  }

  /// Process API response
  static ApiResponse _processResponse(
    http.Response response, {
    required String url,
    required String method,
    required String endpoint,
    required dynamic context,
    required bool showErrorSnackbar,
  }) {
    // Success responses
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        final data = jsonDecode(response.body);
        developer.log('✅ SUCCESS - $endpoint', name: 'API');
        _logJson('🔍 Parsed', jsonEncode(data));
        developer.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━', name: 'API');
        return ApiResponse(
          success: true,
          statusCode: response.statusCode,
          data: data,
          rawBody: response.body,
          message: 'Success',
        );
      } catch (e) {
        // If JSON parsing fails, return raw body
        developer.log('✅ SUCCESS (Raw body) - $endpoint', name: 'API');
        developer.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━', name: 'API');
        return ApiResponse(
          success: true,
          statusCode: response.statusCode,
          rawBody: response.body,
          message: 'Success',
        );
      }
    }

    // Error responses
    String errorMessage = _getErrorMessage(response);

    developer.log('❌ ERROR - $endpoint (${response.statusCode})', name: 'API');
    developer.log('Message: $errorMessage', name: 'API');
    developer.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━', name: 'API');

    if (showErrorSnackbar) {
      snackBar(context: context, text: errorMessage);
    }

    return ApiResponse(
      success: false,
      statusCode: response.statusCode,
      message: errorMessage,
      rawBody: response.body,
    );
  }

  /// Extract user-friendly error message from response
  static String _getErrorMessage(http.Response response) {
    // Check if response is HTML error page
    if (response.body.trim().toLowerCase().startsWith('<!doctype') ||
        response.body.trim().toLowerCase().startsWith('<html')) {
      // Check for specific error types in HTML
      if (response.body.contains('ETIMEDOUT') ||
          response.body.contains('timeout')) {
        return 'Connection timeout. Please check your internet and try again.';
      }
      if (response.body.contains('ECONNREFUSED')) {
        return 'Unable to connect to server. Please try again later.';
      }
      if (response.body.contains('ENOTFOUND')) {
        return 'Server not found. Please check your connection.';
      }

      // Generic error for other HTML responses
      return 'Something went wrong. Please try again.';
    }

    // Try to parse JSON error response
    try {
      final data = jsonDecode(response.body);
      if (data is Map) {
        // Check common error message fields
        final message = data['message'] ??
            data['error'] ??
            data['Message'] ??
            data['Error'];
        if (message != null) {
          return message.toString();
        }
      }
    } catch (e) {
      // Not JSON, continue to status code based messages
    }

    // Status code based messages
    switch (response.statusCode) {
      case 400:
        return 'Invalid request. Please check your input.';
      case 401:
        return 'Unauthorized. Please login again.';
      case 403:
        return 'Access denied.';
      case 404:
        return 'Resource not found.';
      case 408:
        return 'Request timeout. Please try again.';
      case 429:
        return 'Too many requests. Please wait and try again.';
      case 500:
        return 'Server error. Please try again later.';
      case 502:
        return 'Bad gateway. Please try again later.';
      case 503:
        return 'Service unavailable. Please try again later.';
      case 504:
        return 'Gateway timeout. Please try again later.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  /// Convert exception to user-friendly error
  static String _getUserFriendlyError(String error) {
    final lowerError = error.toLowerCase();

    if (lowerError.contains('socket') ||
        lowerError.contains('network') ||
        lowerError.contains('connection')) {
      return 'Connection error. Please check your internet.';
    }

    if (lowerError.contains('timeout')) {
      return 'Connection timeout. Please try again.';
    }

    if (lowerError.contains('certificate') || lowerError.contains('ssl')) {
      return 'Security error. Please try again.';
    }

    if (lowerError.contains('format') || lowerError.contains('parse')) {
      return 'Invalid response from server.';
    }

    return 'Something went wrong. Please try again.';
  }
}

ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? snackBar(
    {required dynamic context, required String text}) {
  if (context == null) return null;
  try {
    final messenger = ScaffoldMessenger.maybeOf(context as BuildContext);
    if (messenger == null) return null;
    return messenger.showSnackBar(
      SnackBar(
        content: Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black,
          ),
        ),
        backgroundColor: AppTheme.appColor,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  } catch (e) {
    debugPrint('snackBar error: $e');
    return null;
  }
}

/// API Response model
class ApiResponse {
  final bool success;
  final int statusCode;
  final dynamic data;
  final String? rawBody;
  final String message;

  ApiResponse({
    required this.success,
    required this.statusCode,
    this.data,
    this.rawBody,
    required this.message,
  });

  /// Check if response contains specific data
  bool get hasData => data != null;

  /// Get data as Map
  Map<String, dynamic>? get dataAsMap =>
      data is Map ? data as Map<String, dynamic> : null;

  /// Get data as List
  List<dynamic>? get dataAsList => data is List ? data as List<dynamic> : null;

  @override
  String toString() {
    return 'ApiResponse(success: $success, statusCode: $statusCode, message: $message)';
  }


  
}


