import 'package:flutter/material.dart';

import '../models.dart';
import '../repository.dart';
import '../theme.dart';

class LoginScreen extends StatefulWidget {
  final Repository repo;
  final VoidCallback? onGuest;
  const LoginScreen({super.key, required this.repo, this.onGuest});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final code = TextEditingController();
  bool waitingCode = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    code.dispose();
    super.dispose();
  }

  void submit() {
    if (!waitingCode) {
      final ok =
          name.text.trim().isNotEmpty && phone.text.trim().length >= 9;
      setState(() {
        error = ok ? null : 'اكتب اسمك ورقم من 9 خانات على الأقل';
        waitingCode = ok;
      });
    } else if (code.text.trim() != '1234') {
      setState(() => error = 'الرمز غلط، جرّب 1234');
    } else {
      widget.repo.login(User(name.text.trim(), phone.text.trim()));
      if (widget.onGuest == null) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.onGuest == null ? AppBar() : null,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 24),
            const Center(
              child: SizedBox(width: 110, height: 110, child: Picture('B')),
            ),
            const SizedBox(height: 12),
            Text('Booking Advisor',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium),
            const Text('احجز طاولتك بالمطعم أو الكافيه بثواني',
                textAlign: TextAlign.center, style: TextStyle(color: muted)),
            const SizedBox(height: 24),
            if (!waitingCode) ...[
              TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'الاسم')),
              const SizedBox(height: 12),
              TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'رقم الهاتف')),
            ] else ...[
              const Text('نسخة تجريبية، ما بتوصلك رسالة. رمز التجربة: 1234',
                  textAlign: TextAlign.center),
              const SizedBox(height: 12),
              TextField(
                  controller: code,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'رمز التأكيد')),
            ],
            if (error != null)
              Text(error!, style: const TextStyle(color: Color(0xFFFF9D80))),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: submit,
              child: Text(waitingCode ? 'تأكيد' : 'تسجيل الدخول'),
            ),
            if (widget.onGuest != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: widget.onGuest,
                child: const Text('تصفّح بدون حساب'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
