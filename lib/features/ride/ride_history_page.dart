import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RideHistoryPage extends StatelessWidget {
  const RideHistoryPage({super.key});

  Future<List<dynamic>> _getRides() async {
    final user = Supabase.instance.client.auth.currentUser;

    final response = await Supabase.instance.client
        .from('rides')
        .select()
        .eq('customer_id', user!.id)
        .order('created_at', ascending: false);

    return response;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Ride History")),
      body: FutureBuilder(
        future: _getRides(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final rides = snapshot.data!;

          if (rides.isEmpty) {
            return const Center(child: Text("No rides yet"));
          }

          return ListView.builder(
            itemCount: rides.length,
            itemBuilder: (context, index) {
              final ride = rides[index];

              return ListTile(
                title: Text("Status: ${ride['status']}"),
                subtitle: Text("Fare: ${ride['estimated_fare']} EGP"),
              );
            },
          );
        },
      ),
    );
  }
}
