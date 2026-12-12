import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Voice input through the browser's speech recognition (Chrome, Edge and
/// Safari have it; Firefox does not). The browser may send the audio to its
/// own speech service, which is why it asks for microphone permission.
class SpeechListener {
  JSObject? _rec;

  JSFunction? get _ctor {
    for (final name in ['SpeechRecognition', 'webkitSpeechRecognition']) {
      if (globalContext.has(name)) {
        return globalContext.getProperty<JSFunction>(name.toJS);
      }
    }
    return null;
  }

  bool get supported => _ctor != null;

  void start({
    required void Function(String text, bool isFinal) onText,
    required void Function() onDone,
    required void Function(String reason) onError,
    String lang = 'en-US',
  }) {
    final ctor = _ctor;
    if (ctor == null) {
      onError('This browser has no voice input. Try Chrome or Edge.');
      return;
    }
    stop();
    final rec = ctor.callAsConstructor<JSObject>();
    rec.setProperty('lang'.toJS, lang.toJS);
    rec.setProperty('interimResults'.toJS, true.toJS);
    rec.setProperty('continuous'.toJS, false.toJS);
    rec.setProperty(
      'onresult'.toJS,
      ((JSObject e) {
        final results = e.getProperty<JSObject>('results'.toJS);
        final n = results.getProperty<JSNumber>('length'.toJS).toDartInt;
        final buf = StringBuffer();
        var isFinal = false;
        for (var i = 0; i < n; i++) {
          final r = results.callMethod<JSObject>('item'.toJS, i.toJS);
          final alt = r.callMethod<JSObject>('item'.toJS, 0.toJS);
          buf.write(alt.getProperty<JSString>('transcript'.toJS).toDart);
          buf.write(' ');
          isFinal = r.getProperty<JSBoolean>('isFinal'.toJS).toDart;
        }
        onText(buf.toString().trim(), isFinal);
      }).toJS,
    );
    rec.setProperty(
      'onerror'.toJS,
      ((JSObject e) {
        final code = e.getProperty<JSString>('error'.toJS).toDart;
        onError(switch (code) {
          'not-allowed' || 'service-not-allowed' =>
            'Microphone access was blocked. Allow it in the browser and try again.',
          'no-speech' => 'No speech heard. Try again.',
          'audio-capture' => 'No microphone found.',
          _ => 'Voice input stopped ($code).',
        });
      }).toJS,
    );
    rec.setProperty('onend'.toJS, (() => onDone()).toJS);
    _rec = rec;
    try {
      rec.callMethod<JSAny?>('start'.toJS);
    } on Object {
      onError('Could not start the microphone.');
    }
  }

  void stop() {
    final r = _rec;
    _rec = null;
    if (r == null) return;
    try {
      r.callMethod<JSAny?>('stop'.toJS);
    } on Object {
      // Already stopped.
    }
  }
}
