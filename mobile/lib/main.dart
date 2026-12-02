import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/material.dart';

import 'terminology.dart';

@JS('localStorage.getItem')
external JSString? readValue(JSString key);
@JS('localStorage.setItem')
external void writeValue(JSString key, JSString value);

const key = 'terminal-course-v1';
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Map state = {};
  try {
    state = jsonDecode(readValue(key.toJS)?.toDart ?? '{}');
  } catch (_) {}
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Термины 1С',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff49593d)),
      ),
      home: TerminologyPage(
        embedded: true,
        progress: state,
        onSave: () {
          try {
            writeValue(key.toJS, jsonEncode(state).toJS);
          } catch (_) {}
        },
      ),
    ),
  );
}
