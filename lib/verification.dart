import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'repository.dart';
import 'share.dart';
import 'theme.dart';

/// توثيق الحسابات: اختياري، وما بيمنع أي ميزة.

const badgeColors = {
  'customer': Color(0xFF1877F2), // أزرق
  'merchant': Color(0xFF178A4A), // أخضر
  'driver': Color(0xFFFF7A00), // برتقالي
  'admin': Color(0xFFD4A017), // ذهبي
};

const roleNames = {
  'customer': 'زبون',
  'merchant': 'صاحب مطعم',
  'driver': 'دليفري',
};

const statusNames = {
  'pending': 'قيد المراجعة',
  'verified': 'موثّق',
  'rejected': 'مرفوض',
  'suspended': 'معلّق',
};

const statusColors = {
  'pending': Color(0xFFC77700),
  'verified': Color(0xFF178A4A),
  'rejected': Color(0xFFD93025),
  'suspended': Color(0xFF7A7275),
};

const docNames = {
  'front': 'الهوية، الوجه الأمامي',
  'back': 'الهوية، الوجه الخلفي',
  'selfie': 'صورتك وإنت حامل الهوية',
  'license': 'رخصة القيادة',
  'vehicle': 'المركبة مع رقم اللوحة',
  'commercial': 'السجل التجاري أو رخصة المحل',
  'storefront': 'واجهة المحل',
};

const requiredDocs = ['front', 'back'];

List<String> docsFor(String role) => [
      ...requiredDocs,
      'selfie',
      if (role == 'driver') ...['license', 'vehicle'],
      if (role == 'merchant') ...['commercial', 'storefront'],
    ];

/// علامة الصح الملونة جنب الاسم. بدون نوع ما بتظهر.
class VerifyBadge extends StatelessWidget {
  final String? kind;
  final double size;
  const VerifyBadge(this.kind, {super.key, this.size = 18});

  @override
  Widget build(BuildContext context) {
    final color = badgeColors[kind];
    if (color == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 4),
      child: Icon(Icons.verified,
          size: size, color: color, semanticLabel: 'حساب موثّق'),
    );
  }
}

/// «قيد المراجعة / موثّق / مرفوض / معلّق / غير موثّق».
class StatusChip extends StatelessWidget {
  final String? status;
  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = statusColors[status] ?? muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(28),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(statusNames[status] ?? 'غير موثّق',
          style: TextStyle(
              color: color, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

DocumentReference<Map<String, dynamic>> _doc(String uid) =>
    FirebaseFirestore.instance.collection('verifications').doc(uid);

DocumentReference<Map<String, dynamic>> _badge(String uid) =>
    FirebaseFirestore.instance.collection('badges').doc(uid);

/// يحذف مستندات التوثيق وصورة الحساب.
Future<void> wipeVerification(String uid) async {
  final db = FirebaseFirestore.instance;
  for (final drop in <Future<void> Function()>[
    () async {
      for (final key in docNames.keys) {
        await _doc(uid).collection('docs').doc(key).delete();
      }
      await _doc(uid).delete();
    },
    () => _badge(uid).delete(),
    () => db.collection('profiles').doc(uid).delete(),
  ]) {
    try {
      await drop().timeout(const Duration(seconds: 15));
    } catch (_) {}
  }
}

/// صفحة الزبون أو المطعم أو الدليفري.
class VerificationPage extends StatefulWidget {
  final Repository repo;
  const VerificationPage({super.key, required this.repo});

  @override
  State<VerificationPage> createState() => _VerificationPageState();
}

class _VerificationPageState extends State<VerificationPage> {
  late final name = TextEditingController(
      text: widget.repo.verification?['name'] ?? widget.repo.user?.name);
  late final phone = TextEditingController(
      text: widget.repo.verification?['phone'] ?? widget.repo.user?.phone);
  late final address = TextEditingController(
      text: widget.repo.verification?['address'] ?? '');
  final Map<String, String> picked = {}; // صور جديدة لسا ما انبعتت
  bool busy = false;
  String? message;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    address.dispose();
    super.dispose();
  }

  Set<String> get uploaded => {
        for (final k in (widget.repo.verification?['docs'] as List? ?? []))
          '$k'
      };

  Future<void> pick(String key) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera, color: gold),
              title: const Text('صوّر بالكاميرا'),
              onTap: () => Navigator.pop(sheet, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: gold),
              title: const Text('اختار من الصور'),
              onTap: () => Navigator.pop(sheet, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final file = await ImagePicker().pickImage(
          source: source, maxWidth: 1200, maxHeight: 1200, imageQuality: 60);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        if (bytes.length > 700000) {
          message = 'الصورة كبيرة، صوّرها مرة تانية';
        } else {
          picked[key] = base64Encode(bytes);
          message = null;
        }
      });
    } catch (_) {
      if (mounted) setState(() => message = 'ما قدرنا نفتح الصورة');
    }
  }

  Future<void> send() async {
    final repo = widget.repo;
    final uid = repo.uid;
    final role = repo.verifyRole;
    final have = {...uploaded, ...picked.keys};
    if (name.text.trim().isEmpty ||
        phone.text.trim().length < 9 ||
        address.text.trim().isEmpty) {
      setState(() => message = 'عبّي الاسم ورقم التلفون والعنوان');
      return;
    }
    if (!requiredDocs.every(have.contains)) {
      setState(() => message = 'لازم صورة الهوية من الوجهين');
      return;
    }
    if (uid == null) return;
    setState(() {
      busy = true;
      message = null;
    });
    String result;
    try {
      final batch = FirebaseFirestore.instance.batch();
      batch.set(_doc(uid), {
        'role': role,
        'venue': role == 'merchant' ? repo.ownedVenue : '',
        'name': name.text.trim(),
        'phone': phone.text.trim(),
        'address': address.text.trim(),
        'status': 'pending',
        'note': '',
        'docs': [...have.where(docNames.containsKey)],
        'updated': DateTime.now().millisecondsSinceEpoch,
      });
      for (final e in picked.entries) {
        batch.set(_doc(uid).collection('docs').doc(e.key), {'data': e.value});
      }
      batch.delete(_badge(uid));
      await batch.commit().timeout(const Duration(seconds: 90));
      picked.clear();
      result = 'انبعت طلبك، وهلق قيد المراجعة';
    } catch (e) {
      result = 'ما انبعت: $e';
    }
    if (mounted) {
      setState(() {
        busy = false;
        message = result;
      });
    }
  }

  Widget input(TextEditingController c, String label,
          {TextInputType? keyboard}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          keyboardType: keyboard,
          decoration: InputDecoration(labelText: label),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.repo,
        builder: (context, _) {
          final repo = widget.repo;
          final current = repo.verification;
          final status = current?['status'] as String?;
          final note = '${current?['note'] ?? ''}';
          final role = repo.verifyRole;
          if (repo.user == null) {
            return const Center(child: Text('سجّل الدخول أولاً'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Text('توثيق حساب ${roleNames[role]}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  VerifyBadge(status == 'verified' ? role : null),
                  const Spacer(),
                  StatusChip(status),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                  'التوثيق اختياري. صورك ما بيشوفها غيرك وإدارة ريفو.',
                  style: TextStyle(color: muted, fontSize: 12)),
              if (note.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('ملاحظة الإدارة: $note',
                      style: const TextStyle(color: danger)),
                ),
              const SizedBox(height: 16),
              input(name, 'الاسم الكامل متل الهوية'),
              input(phone, 'رقم التلفون', keyboard: TextInputType.phone),
              input(address, 'العنوان'),
              for (final key in docsFor(role))
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: cardBox(),
                  child: ListTile(
                    leading: picked[key] != null
                        ? Image.memory(base64Decode(picked[key]!),
                            width: 48, height: 48, fit: BoxFit.cover)
                        : Icon(
                            uploaded.contains(key)
                                ? Icons.check_circle
                                : Icons.add_a_photo_outlined,
                            color: uploaded.contains(key) ? success : gold),
                    title: Text(docNames[key]!,
                        style: const TextStyle(fontSize: 14)),
                    subtitle: Text(
                        '${requiredDocs.contains(key) ? 'مطلوبة' : 'اختيارية'}'
                        '${picked[key] != null ? ' · جاهزة للإرسال' : uploaded.contains(key) ? ' · مرفوعة' : ''}',
                        style: const TextStyle(color: muted, fontSize: 11)),
                    onTap: busy ? null : () => pick(key),
                  ),
                ),
              if (message != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(message!, textAlign: TextAlign.center),
                ),
              FilledButton.icon(
                onPressed: busy ? null : send,
                icon: const Icon(Icons.verified_user),
                label: Text(busy
                    ? 'عم ينبعت، لا تسكّر الصفحة...'
                    : status == null
                        ? 'أرسل طلب التوثيق'
                        : 'أرسل من جديد'),
              ),
              if (status == 'verified')
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text('إذا بعتت من جديد بتنشال العلامة لحتى توافق الإدارة',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted, fontSize: 11)),
                ),
              const SizedBox(height: 24),
            ],
          );
        },
      );
}

/// للمدير: كل طلبات التوثيق.
class VerificationAdminPage extends StatelessWidget {
  const VerificationAdminPage({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: FirebaseFirestore.instance
            .collection('verifications')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('تأكد إنك نشرت القواعد الجديدة'));
          }
          final docs = snapshot.data?.docs;
          if (docs == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (docs.isEmpty) {
            return const Center(child: Text('ما في طلبات توثيق'));
          }
          // اللي قيد المراجعة أولاً
          final list = [...docs]..sort((a, b) {
              int rank(Map m) => m['status'] == 'pending' ? 0 : 1;
              final r = rank(a.data()).compareTo(rank(b.data()));
              return r != 0
                  ? r
                  : '${b.data()['updated']}'.compareTo('${a.data()['updated']}');
            });
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final d in list)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: cardBox(),
                  child: ListTile(
                    title: Text('${d.data()['name']}'),
                    subtitle: Text(
                        '${roleNames[d.data()['role']]} · ${d.data()['phone']}'),
                    trailing: StatusChip(d.data()['status'] as String?),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => _Review(uid: d.id))),
                  ),
                ),
            ],
          );
        },
      );
}

class _Review extends StatefulWidget {
  final String uid;
  const _Review({required this.uid});

  @override
  State<_Review> createState() => _ReviewState();
}

class _ReviewState extends State<_Review> {
  late final request = _doc(widget.uid).snapshots();
  late final images = _doc(widget.uid).collection('docs').get();
  late final photo =
      FirebaseFirestore.instance.collection('profiles').doc(widget.uid).get();
  bool busy = false;

  Future<String?> ask(String title) async {
    var text = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: TextField(
          autofocus: true,
          maxLength: 300,
          onChanged: (v) => text = v,
          decoration: const InputDecoration(labelText: 'السبب أو المطلوب'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('رجوع')),
          FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('تأكيد')),
        ],
      ),
    );
    return ok == true && text.trim().isNotEmpty ? text.trim() : null;
  }

  Future<void> decide(Map<String, dynamic> m, String status,
      [String note = '']) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => busy = true);
    String result = 'انحفظ';
    try {
      final batch = FirebaseFirestore.instance.batch();
      batch.update(_doc(widget.uid), {
        'status': status,
        'note': note,
        'updated': DateTime.now().millisecondsSinceEpoch,
      });
      if (status == 'verified') {
        batch.set(_badge(widget.uid), {
          'kind': m['role'],
          'venue': m['venue'] ?? '',
          'verified': true,
        });
      } else {
        batch.delete(_badge(widget.uid));
      }
      await batch.commit().timeout(const Duration(seconds: 20));
    } catch (e) {
      result = 'ما انحفظ: $e';
    }
    messenger.showSnackBar(SnackBar(content: Text(result)));
    if (mounted) setState(() => busy = false);
  }

  Widget picture(String title, String data) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => Dialog(
                    child: InteractiveViewer(
                        maxScale: 5,
                        child: Image.memory(base64Decode(data)))),
              ),
              child: Image.memory(base64Decode(data),
                  height: 190, fit: BoxFit.contain, gaplessPlayback: true),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مراجعة التوثيق'), backgroundColor: bg),
        body: StreamBuilder(
          stream: request,
          builder: (context, snapshot) {
            final m = snapshot.data?.data();
            if (m == null) {
              return const Center(child: CircularProgressIndicator());
            }
            final phone = '${m['phone']}';
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(children: [
                  Expanded(
                      child: Text('${m['name']}',
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w700))),
                  StatusChip(m['status'] as String?),
                ]),
                Text([
                  roleNames[m['role']],
                  if ('${m['venue'] ?? ''}'.isNotEmpty) m['venue'],
                ].join(' · ')),
                Text('العنوان: ${m['address']}'),
                TextButton.icon(
                  onPressed: () => callPhone(context, phone),
                  icon: const Icon(Icons.call),
                  label: Text(phone),
                ),
                FutureBuilder(
                  future: photo,
                  builder: (context, s) {
                    final data = s.data?.data()?['data'] as String?;
                    return data == null
                        ? const SizedBox.shrink()
                        : picture('صورة الحساب', data);
                  },
                ),
                FutureBuilder(
                  future: images,
                  builder: (context, s) {
                    if (s.hasError) return const Text('ما انفتحت الصور');
                    if (s.data == null) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final d in s.data!.docs)
                          picture(
                              docNames[d.id] ?? d.id, '${d.data()['data']}'),
                      ],
                    );
                  },
                ),
                FilledButton.icon(
                  onPressed: busy ? null : () => decide(m, 'verified'),
                  icon: const Icon(Icons.verified),
                  label: const Text('قبول وتوثيق'),
                ),
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () async {
                          final note = await ask('رفض الطلب');
                          if (note != null) await decide(m, 'rejected', note);
                        },
                  icon: const Icon(Icons.cancel_outlined, color: danger),
                  label: const Text('رفض مع ذكر السبب'),
                ),
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () async {
                          final note = await ask('تعليق أو طلب مستندات');
                          if (note != null) await decide(m, 'suspended', note);
                        },
                  icon: const Icon(Icons.pause_circle_outline),
                  label: const Text('تعليق / طلب مستندات إضافية'),
                ),
              ],
            );
          },
        ),
      );
}
