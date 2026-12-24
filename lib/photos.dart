import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'appearance.dart';

/// صور الأماكن والأصناف، محفوظة مضغوطة في Firestore.
String photoId(String venue, [String? item]) =>
    (item == null ? venue : '${venue}__$item').replaceAll('/', '-');

final Map<String, ValueNotifier<Uint8List?>> _cache = {};

ValueNotifier<Uint8List?> _photo(String id) {
  final found = _cache[id];
  if (found != null) return found;
  final notifier = ValueNotifier<Uint8List?>(null);
  _cache[id] = notifier;
  _load(id, notifier);
  return notifier;
}

Future<void> _load(String id, ValueNotifier<Uint8List?> notifier) async {
  try {
    final doc =
        await FirebaseFirestore.instance.collection('photos').doc(id).get();
    final data = doc.data()?['data'] as String?;
    if (data != null) notifier.value = base64Decode(data);
  } catch (_) {
    _cache.remove(id); // نعيد المحاولة في المرة القادمة
  }
}

/// يختار صورة من التلفون ويرفعها. يعيد رسالة للمستخدم.
Future<String?> uploadPhoto(String id, String venue) async {
  try {
    final file = await ImagePicker().pickImage(
        source: ImageSource.gallery, maxWidth: 900, imageQuality: 60);
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.length > 700000) return 'الصورة كبيرة، اختار غيرها';
    await FirebaseFirestore.instance.collection('photos').doc(id).set({
      'venue': venue,
      'data': base64Encode(bytes),
    }).timeout(const Duration(seconds: 30));
    _photo(id).value = bytes;
    return 'انضافت الصورة';
  } catch (e) {
    return 'ما انحفظت الصورة: $e';
  }
}

/// الصورة إن وجدت، وإلا [fallback].
class Photo extends StatelessWidget {
  final String id;
  final Widget fallback;
  final BoxFit fit;
  const Photo(this.id,
      {super.key, required this.fallback, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Uint8List?>(
        valueListenable: _photo(id),
        builder: (_, bytes, __) => bytes == null
            ? fallback
            : KeepColors(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.memory(bytes,
                      fit: fit,
                      width: double.infinity,
                      height: double.infinity,
                      gaplessPlayback: true),
                ),
              ),
      );
}
