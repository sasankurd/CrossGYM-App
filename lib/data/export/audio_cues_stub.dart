/// Sound and screen-awake helpers. Only the web build has them.
bool get canBeep => false;
void beep({double hz = 880, int ms = 150, double volume = 0.3}) {}
bool get canSpeak => false;
void speak(String text) {}
Future<void> keepAwake(bool on) async {}
