import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

void main() {
  runApp(MyApp());
}

final FlutterLocalNotificationsPlugin notificationsPlugin =
    FlutterLocalNotificationsPlugin();

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: TrackingPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class TrackingPage extends StatefulWidget {
  @override
  _TrackingPageState createState() => _TrackingPageState();
}

class _TrackingPageState extends State<TrackingPage> {
  StreamSubscription<Position>? stream;
  Timer? stillTimer;

  bool isTracking = false;
  bool inPause = false;

  Position? startPosition;

  @override
  void initState() {
    super.initState();
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    notificationsPlugin.initialize(
      const InitializationSettings(android: androidSettings),
    );
  }

  void startTracking() async {
    await Geolocator.requestPermission();

    setState(() => isTracking = true);

    stream = Geolocator.getPositionStream().listen((pos) {
      handlePosition(pos);
    });
  }

  void stopTracking() {
    stream?.cancel();
    stillTimer?.cancel();
    setState(() => isTracking = false);
  }

  void handlePosition(Position pos) {
    if (startPosition == null) {
      startPosition = pos;
      return;
    }

    double distance = Geolocator.distanceBetween(
      startPosition!.latitude,
      startPosition!.longitude,
      pos.latitude,
      pos.longitude,
    );

    if (distance <= 30) {
      if (stillTimer == null) {
        stillTimer = Timer(Duration(minutes: 5), () {
          sendNotification("Je staat al 5 minuten stil");
        });
      }
    } else {
      startPosition = pos;
      stillTimer?.cancel();
      stillTimer = null;

      if (inPause && distance > 40) {
        sendNotification("Pauze gedaan?");
      }
    }
  }

  void startPause() {
    setState(() => inPause = true);
  }

  void stopPause() {
    setState(() => inPause = false);
  }

  Future<void> sendNotification(String text) async {
    const androidDetails = AndroidNotificationDetails(
      'taxi_channel',
      'Taxi meldingen',
      importance: Importance.max,
      priority: Priority.high,
    );

    await notificationsPlugin.show(
      0,
      'TEST',
      text,
      const NotificationDetails(android: androidDetails),
    );
  }

  @override
  void dispose() {
    stream?.cancel();
    stillTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("TEST")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: isTracking ? stopTracking : startTracking,
              child: Text(isTracking ? "STOP" : "START"),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: inPause ? stopPause : startPause,
              child: Text(inPause ? "EINDE PAUZE" : "PAUZE"),
            ),
          ],
        ),
      ),
    );
  }
}
