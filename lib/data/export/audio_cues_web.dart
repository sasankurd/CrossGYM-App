import 'dart:js_interop';
import 'dart:js_interop_unsafe';

JSObject? _ctx;
JSObject? _lock;

JSObject? _context() {
  final existing = _ctx;
  if (existing != null) return existing;
  for (final name in ['AudioContext', 'webkitAudioContext']) {
    if (globalContext.has(name)) {
      try {
        _ctx = globalContext
            .getProperty<JSFunction>(name.toJS)
            .callAsConstructor<JSObject>();
        return _ctx;
      } on Object {
        return null;
      }
    }
  }
  return null;
}

bool get canBeep =>
    globalContext.has('AudioContext') || globalContext.has('webkitAudioContext');

/// A short tone. Browsers only allow sound after a tap, so the first call
/// must come from the Start button.
void beep({double hz = 880, int ms = 150, double volume = 0.3}) {
  final c = _context();
  if (c == null) return;
  try {
    c.callMethod<JSAny?>('resume'.toJS);
    final osc = c.callMethod<JSObject>('createOscillator'.toJS);
    final gain = c.callMethod<JSObject>('createGain'.toJS);
    osc.setProperty('type'.toJS, 'sine'.toJS);
    osc
        .getProperty<JSObject>('frequency'.toJS)
        .setProperty('value'.toJS, hz.toJS);
    gain
        .getProperty<JSObject>('gain'.toJS)
        .setProperty('value'.toJS, volume.toJS);
    osc.callMethod<JSAny?>('connect'.toJS, gain);
    gain.callMethod<JSAny?>(
        'connect'.toJS, c.getProperty<JSObject>('destination'.toJS));
    final t = c.getProperty<JSNumber>('currentTime'.toJS).toDartDouble;
    osc.callMethod<JSAny?>('start'.toJS, t.toJS);
    osc.callMethod<JSAny?>('stop'.toJS, (t + ms / 1000).toJS);
  } on Object {
    // No sound is better than a crash mid-workout.
  }
}

bool get canSpeak =>
    globalContext.has('speechSynthesis') &&
    globalContext.has('SpeechSynthesisUtterance');

void speak(String text) {
  if (!canSpeak) return;
  try {
    final synth = globalContext.getProperty<JSObject>('speechSynthesis'.toJS);
    final u = globalContext
        .getProperty<JSFunction>('SpeechSynthesisUtterance'.toJS)
        .callAsConstructor<JSObject>(text.toJS);
    synth.callMethod<JSAny?>('cancel'.toJS);
    synth.callMethod<JSAny?>('speak'.toJS, u);
  } on Object {
    // Ignore.
  }
}

/// Asks the browser to keep the screen on while a timer runs.
Future<void> keepAwake(bool on) async {
  try {
    if (!on) {
      _lock?.callMethod<JSAny?>('release'.toJS);
      _lock = null;
      return;
    }
    final nav = globalContext.getProperty<JSObject>('navigator'.toJS);
    if (!nav.has('wakeLock')) return;
    final p = nav
        .getProperty<JSObject>('wakeLock'.toJS)
        .callMethod<JSPromise<JSObject>>('request'.toJS, 'screen'.toJS);
    _lock = await p.toDart;
  } on Object {
    // Not allowed or not supported: the timer still works.
  }
}
