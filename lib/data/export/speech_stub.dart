/// Speech input is only available in a web browser.
class SpeechListener {
  bool get supported => false;

  /// Starts listening. [onText] gets the words heard so far, [onDone] is
  /// called when listening stops, [onError] with a short reason.
  void start({
    required void Function(String text, bool isFinal) onText,
    required void Function() onDone,
    required void Function(String reason) onError,
    String lang = 'en-US',
  }) =>
      onError('Voice input is not available here.');

  void stop() {}
}
