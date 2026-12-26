import 'package:flutter/material.dart';

import '../theme.dart';
import '../voice.dart';

typedef WrittenAddress = ({String governorate, String hint, String voice});

/// وصف العنوان بالكتابة أو بالصوت، متل محادثة واتساب.
class AddressPage extends StatefulWidget {
  const AddressPage({super.key});

  @override
  State<AddressPage> createState() => _AddressPageState();
}

class _AddressPageState extends State<AddressPage> {
  final text = TextEditingController();
  String governorate = 'درعا';
  String voice = '';
  String? problem;

  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  void save() {
    final hint = text.text.trim();
    if (hint.isEmpty && voice.isEmpty) {
      setState(() => problem = 'اكتب عنوانك أو سجّل رسالة صوتية');
      return;
    }
    Navigator.of(context).pop<WrittenAddress>(
        (governorate: governorate, hint: hint, voice: voice));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('إضافة عنوان جديد')),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final g in const ['درعا', 'دمشق', 'ريف دمشق'])
                      ChoiceChip(
                        label: Text(g),
                        selected: governorate == g,
                        selectedColor: brand,
                        onSelected: (_) => setState(() => governorate = g),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: voice.isEmpty
                      ? const SizedBox()
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            VoiceButton(data: voice),
                            TextButton.icon(
                              onPressed: () => setState(() => voice = ''),
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('امسح التسجيل'),
                            ),
                          ],
                        ),
                ),
              ),
              if (problem != null)
                Text(problem!, style: const TextStyle(color: danger)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: text,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 300,
                        decoration: const InputDecoration(
                            hintText: 'ابدأ بالكتابة', counterText: ''),
                      ),
                    ),
                    const SizedBox(width: 8),
                    MicButton(
                      onRecorded: (v) => setState(() {
                        voice = v;
                        problem = null;
                      }),
                      onProblem: (p) => setState(() => problem = p),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                    'ساعد الكابتن يوصلك: اكتب عنوانك بالتفصيل، أو سجّل رسالة صوتية تشرح وين مكانك.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: muted, fontSize: 12)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: save,
                    icon: const Icon(Icons.check),
                    label: const Text('تم'),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}
