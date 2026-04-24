import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:audioplayers/audioplayers.dart';

class RideStatusPage extends StatefulWidget {
  final String rideId;

  const RideStatusPage({super.key, required this.rideId});

  @override
  State<RideStatusPage> createState() => _RideStatusPageState();
}

class _RideStatusPageState extends State<RideStatusPage> {
  String status = "loading";
  final AudioPlayer player = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    Supabase.instance.client
        .from('rides')
        .stream(primaryKey: ['id'])
        .eq('id', widget.rideId)
        .listen((data) async {
          if (data.isNotEmpty) {
            final newStatus = data.first['status'];

            if (newStatus == 'accepted') {
              await player.play(AssetSource('accepted.mp3'));
            }

            if (!mounted) return;

            setState(() {
              status = newStatus;
            });
          }
        });
  }

  Future<void> cancelRide() async {
    final user = Supabase.instance.client.auth.currentUser;

    await Supabase.instance.client
        .from('rides')
        .update({'status': 'cancelled'}).eq('id', widget.rideId);

    await Supabase.instance.client.from('transactions').insert({
      'user_id': user!.id,
      'amount': -5,
      'type': 'fine',
      'description': 'Cancellation penalty'
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(status),
            if (status == 'requested')
              ElevatedButton(
                onPressed: cancelRide,
                child: const Text("إلغاء الرحلة"),
              )
          ],
        ),
      ),
    );
  }
}
