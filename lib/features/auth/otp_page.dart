import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../navigation/main_navigation_page.dart';

class OtpPage extends StatefulWidget {
  final String phone;
  const OtpPage({super.key, required this.phone});

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final otpController = TextEditingController();

  Future<void> verifyOtp() async {
    final response = await Supabase.instance.client.auth.verifyOTP(
      phone: widget.phone,
      token: otpController.text.trim(),
      type: OtpType.sms,
    );

    if (response.user != null) {
      await Supabase.instance.client.from('users').upsert({
        'id': response.user!.id,
        'phone': widget.phone,
        'role': 'customer',
      });
    }

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const MainNavigationPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Enter OTP"),
            const SizedBox(height: 20),
            TextField(
              controller: otpController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: verifyOtp, child: const Text("Verify")),
          ],
        ),
      ),
    );
  }
}
