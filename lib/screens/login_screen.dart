import 'package:flutter/material.dart';

import '../anim.dart';
import '../repository.dart';
import '../theme.dart';
import '../widgets.dart';

class LoginScreen extends StatefulWidget {
  final Repository repo;
  final bool gate; // بعد حذف الحساب: ما في رجوع للتطبيق بدون دخول
  final VoidCallback? onGuest; // تصفّح بدون حساب
  const LoginScreen(
      {super.key, required this.repo, this.gate = false, this.onGuest});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  bool creating = true;
  bool busy = false;
  bool hidden = true;
  String? message;
  int attempts = 0;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    email.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final mail = email.text.trim();
    if (creating &&
        (name.text.trim().isEmpty || phone.text.trim().length < 9)) {
      setState(() {
        message = 'اكتب اسمك ورقم من 9 خانات على الأقل';
        attempts++;
      });
      return;
    }
    if (!mail.contains('@') || password.text.length < 6) {
      setState(() {
        message = 'اكتب إيميل صحيح وكلمة سر من 6 أحرف على الأقل';
        attempts++;
      });
      return;
    }
    if (creating && confirm.text != password.text) {
      setState(() {
        message = 'كلمتين السر مو متطابقتين';
        attempts++;
      });
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    final repo = widget.repo;
    final navigator = Navigator.of(context);
    final pushed = !widget.gate;
    final error = creating
        ? await repo.register(
            name.text.trim(), phone.text.trim(), mail, password.text)
        : await repo.signIn(mail, password.text);
    if (!mounted) return;
    setState(() {
      busy = false;
      message = error;
      if (error != null) attempts++;
    });
    if (error == null && pushed) navigator.pop();
  }

  Future<void> forgot() async {
    final mail = email.text.trim();
    if (!mail.contains('@')) {
      setState(() => message = 'اكتب إيميلك أولاً');
      return;
    }
    final result = await widget.repo.resetPassword(mail);
    if (mounted) setState(() => message = result);
  }

  Widget field(TextEditingController controller, String label, IconData icon,
          {TextInputType? keyboard, bool secret = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: controller,
          keyboardType: keyboard,
          obscureText: secret && hidden,
          decoration: InputDecoration(
            labelText: label,
            filled: true,
            fillColor: cardColor,
            prefixIcon: Icon(icon, color: gold),
            suffixIcon: secret
                ? IconButton(
                    onPressed: () => setState(() => hidden = !hidden),
                    icon: Icon(
                        hidden ? Icons.visibility : Icons.visibility_off),
                  )
                : null,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final fields = [
      if (creating) field(name, 'الاسم الكامل', Icons.person_outline),
      if (creating)
        field(phone, 'رقم الهاتف', Icons.phone_outlined,
            keyboard: TextInputType.phone),
      field(email, 'البريد الإلكتروني', Icons.mail_outline,
          keyboard: TextInputType.emailAddress),
      field(password, 'كلمة السر', Icons.lock_outline, secret: true),
      if (creating)
        field(confirm, 'تأكيد كلمة السر', Icons.lock_outline, secret: true),
    ];
    return Scaffold(
      appBar: !widget.gate
          ? AppBar(backgroundColor: const Color(0xFFFFF8F4))
          : null,
      body: SnowBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
             if (widget.onGuest != null)
               Align(
                 alignment: AlignmentDirectional.centerEnd,
                 child: FilledButton.tonalIcon(
                   onPressed: busy ? null : widget.onGuest,
                   icon: const Icon(Icons.person_outline),
                   label: const Text('دخول كزائر'),
                 ),
               ),
             Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: bg.withAlpha(232),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
               crossAxisAlignment: CrossAxisAlignment.stretch,
               children: [
              const CoffeeCup(),
              Text(creating ? 'أهلاً فيك' : 'اشتقنالك',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 16),
              for (var i = 0; i < fields.length; i++)
                FadeSlideIn(index: i + 1, child: fields[i]),
              if (message != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(message!, textAlign: TextAlign.center),
                ),
              Shake(
                trigger: attempts,
                child: FilledButton.icon(
                  onPressed: busy ? null : submit,
                  icon: Icon(creating ? Icons.person_add : Icons.login),
                  label: Text(busy
                      ? 'لحظة...'
                      : creating
                          ? 'إنشاء حساب'
                          : 'تسجيل الدخول'),
                ),
              ),
              TextButton(
                onPressed: () => setState(() {
                  creating = !creating;
                  message = null;
                }),
                child: Text(creating
                    ? 'عندي حساب، تسجيل الدخول'
                    : 'ما عندي حساب، إنشاء حساب'),
              ),
              if (!creating)
                TextButton(
                    onPressed: forgot, child: const Text('نسيت كلمة السر')),
               ],
              ),
             ),
            ],
          ),
        ),
      ),
    );
  }
}
