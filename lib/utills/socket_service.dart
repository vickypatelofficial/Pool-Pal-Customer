import 'dart:async';
import 'dart:developer' as developer;
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:poolpal/common_code/config.dart';

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  IO.Socket? _socket;
  bool _isConnected = false;

  bool get isConnected => _isConnected;

  void connect() {
    if (_socket != null && _isConnected) return;

    _socket = IO.io(
      Config.imageurl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(double.infinity)
          .setReconnectionDelay(2000)
          .setReconnectionDelayMax(10000)
          .setTimeout(8000)
          .setExtraHeaders({'pingInterval': 10000, 'pingTimeout': 8000})
          .build(),
    );

    _socket?.onConnect((_) {
      developer.log('Socket connected', name: 'SOCKET');
      _isConnected = true;
    });

    _socket?.onDisconnect((_) {
      developer.log('Socket disconnected', name: 'SOCKET');
      _isConnected = false;
    });

    _socket?.onError((error) {
      developer.log('Socket error: $error', name: 'SOCKET');
    });
  }

  void joinTicket(String ticketId, String userId) {
    if (_socket == null || !_isConnected) {
      connect();
    }
    _socket?.emit('join_ticket', {
      'ticket_id': ticketId,
      'user_id': userId,
      'user_type': 'customer',
    });
  }

  void leaveTicket(String ticketId, String userId) {
    _socket?.emit('leave_ticket', {
      'ticket_id': ticketId,
      'user_id': userId,
    });
  }

  void onNewMessage(Function(dynamic) callback) {
    _socket?.on('admin_reply', callback);
  }

  void onTicketStatusUpdate(Function(dynamic) callback) {
    _socket?.on('ticket_status_updated', callback);
  }

  void removeListeners() {
    _socket?.off('admin_reply');
    _socket?.off('ticket_status_updated');
  }

  // ── Ride events ──────────────────────────────────────────────────

  void joinCustomerRoom(String customerId) {
    if (_isConnected) {
      _socket?.emit('join_customer_room', {'customer_id': customerId});
      developer.log('join_customer_room emitted (already connected): $customerId', name: 'SOCKET');
      return;
    }
    connect();
    int attempts = 0;
    Timer.periodic(const Duration(seconds: 1), (timer) {
      attempts++;
      if (_isConnected) {
        _socket?.emit('join_customer_room', {'customer_id': customerId});
        developer.log('join_customer_room emitted after ${attempts}s: $customerId', name: 'SOCKET');
        timer.cancel();
      } else if (attempts >= 10) {
        developer.log('join_customer_room gave up after 10s: $customerId', name: 'SOCKET');
        timer.cancel();
      }
    });
  }

  void onRideComplete(Function(dynamic) callback) {
    _socket?.off('Ride_Complete_Notify');
    _socket?.on('Ride_Complete_Notify', (data) {
      developer.log('Ride_Complete_Notify received: $data', name: 'SOCKET');
      callback(data);
    });
  }

  void onParcelRideComplete(Function(dynamic) callback) {
    _socket?.off('Parcel_Ride_Complete_Notify');
    _socket?.on('Parcel_Ride_Complete_Notify', (data) {
      developer.log('Parcel_Ride_Complete_Notify received: $data',
          name: 'SOCKET');
      callback(data);
    });
  }

  void removeRideListeners() {
    _socket?.off('Ride_Complete_Notify');
    _socket?.off('Parcel_Ride_Complete_Notify');
  }

  void on(String event, Function(dynamic) callback) {
    _socket?.on(event, (data) {
      developer.log('Socket event [$event]: $data', name: 'SOCKET');
      callback(data);
    });
  }

  void off(String event) {
    _socket?.off(event);
  }

  void emit(String event, dynamic data) {
    developer.log('Socket emit [$event]: $data', name: 'SOCKET');
    _socket?.emit(event, data);
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _isConnected = false;
  }
}
