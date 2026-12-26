import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:record/record.dart';

import 'theme.dart';

/// رسائل صوتية قصيرة لوصف العنوان (بحد أقصى دقيقة).
Future<void> playVoice(String name, String base64) async {
  final file = File('${Directory.systemTemp.path}/$name.m4a');
  await file.writeAsBytes(base64Decode(base64));
  final player = AudioPlayer();
  player.onPlayerComplete.listen((_) => player.dispose());
  await player.play(DeviceFileSource(file.path));
}

/// زر استماع لصاحب المطعم والدليفري والزبون.
class VoiceButton extends StatefulWidget {
  final String? requestId; // الصوت محفوظ مع الطلب
  final String? data; // أو لسا ما انبعت
  const VoiceButton({super.key, this.requestId, this.data});

  @override
  State<VoiceButton> createState() => _VoiceButtonState();
}

class _VoiceButtonState extends State<VoiceButton> {
  bool busy = false;

  Future<void> play() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => busy = true);
    try {
      var data = widget.data;
      if (data == null) {
        final doc = await FirebaseFirestore.instance
            .collection('voices')
            .doc(widget.requestId)
            .get();
        data = doc.data()?['data'] as String?;
      }
      if (data == null) throw 'missing';
      await playVoice('voice_${widget.requestId ?? 'new'}', data);
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('ما انفتح التسجيل')));
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
        onPressed: busy ? null : play,
        icon: const Icon(Icons.play_circle_fill, color: gold),
        label: Text(busy ? 'لحظة...' : 'اسمع وصف العنوان'),
      );
}

/// زر الميكروفون: كبسة يبلّش التسجيل، وكبسة يوقف.
class MicButton extends StatefulWidget {
  final ValueChanged<String> onRecorded;
  final ValueChanged<String> onProblem;
  const MicButton(
      {super.key, required this.onRecorded, required this.onProblem});

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton> {
  final recorder = AudioRecorder();
  bool recording = false;
  int takes = 0;

  @override
  void dispose() {
    recorder.dispose();
    super.dispose();
  }

  Future<void> toggle() async {
    try {
      if (recording) return await stop();
      if (!await recorder.hasPermission()) {
        widget.onProblem('لازم تسمح للتطبيق يستعمل الميكروفون');
        return;
      }
      await recorder.start(
          const RecordConfig(
              encoder: AudioEncoder.aacLc,
              bitRate: 32000,
              sampleRate: 22050,
              numChannels: 1),
          path: '${Directory.systemTemp.path}/hint.m4a');
      if (!mounted) return;
      setState(() => recording = true);
      final take = ++takes;
      Future<void>.delayed(const Duration(seconds: 60), () {
        if (mounted && recording && take == takes) stop();
      });
    } catch (_) {
      widget.onProblem('ما قدرنا نسجّل الصوت');
    }
  }

  Future<void> stop() async {
    final path = await recorder.stop();
    if (!mounted) return;
    setState(() => recording = false);
    if (path == null) return;
    final bytes = await File(path).readAsBytes();
    if (bytes.length > 600000) {
      widget.onProblem('التسجيل طويل، سجّل أقصر');
    } else {
      widget.onRecorded(base64Encode(bytes));
    }
  }

  @override
  Widget build(BuildContext context) => IconButton.filled(
        tooltip: recording ? 'وقّف التسجيل' : 'سجّل صوت',
        style: IconButton.styleFrom(
            backgroundColor: recording ? danger : gold),
        onPressed: toggle,
        icon: Icon(recording ? Icons.stop : Icons.mic, color: Colors.white),
      );
}
