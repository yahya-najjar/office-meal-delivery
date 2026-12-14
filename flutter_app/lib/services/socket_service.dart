import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as io;

class SocketEvent {
  final String name;
  final Map<String, dynamic> data;

  SocketEvent(this.name, this.data);
}

class SocketService {
  io.Socket? _socket;
  final _eventsController = StreamController<SocketEvent>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();
  bool _isConnected = false;

  Stream<SocketEvent> get events => _eventsController.stream;
  Stream<bool> get connectionStream => _connectionController.stream;
  bool get isConnected => _isConnected;

  void connect({required String baseUrl, required String token}) {
    disconnect();

    final socket = io.io(
      baseUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .setAuth({'token': token})
          .enableReconnection()
          .setReconnectionDelay(1500)
          .disableAutoConnect()
          .build(),
    );

    socket.onConnect((_) {
      _isConnected = true;
      _connectionController.add(true);
    });

    socket.onDisconnect((_) {
      _isConnected = false;
      _connectionController.add(false);
    });

    socket.onConnectError((_) {
      _isConnected = false;
      _connectionController.add(false);
    });

    for (final eventName in const [
      'order:new',
      'order:created',
      'payment:updated',
      'round:updated',
      'round:progress_updated',
      'catalog:updated',
    ]) {
      socket.on(eventName, (payload) {
        if (payload is Map) {
          _eventsController.add(
            SocketEvent(eventName, Map<String, dynamic>.from(payload)),
          );
        }
      });
    }

    _socket = socket;
    socket.connect();
  }

  void disconnect() {
    if (_socket != null) {
      _socket!.clearListeners();
      _socket!.disconnect();
      _socket!.dispose();
      _socket = null;
    }
    _isConnected = false;
    _connectionController.add(false);
  }

  void dispose() {
    disconnect();
    _eventsController.close();
    _connectionController.close();
  }
}
