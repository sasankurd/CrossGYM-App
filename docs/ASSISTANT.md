# Voice, photo and assistant

**Add by voice (Fuel tab, mic button).** Uses the browser's built-in speech
recognition (Chrome, Edge, Safari; not Firefox). The browser may send audio to
its own speech service and asks for microphone permission. English only. The
words are matched to the food list (`lib/data/food_parser.dart`) by plain word
matching, not AI, so the result is shown for review: change the food, remove a
line, pick the meal, then add. Typing works where voice does not.

**Add from a photo (camera button).** The app does NOT recognise food in
photos. The photo is shown while you tell it what is on the plate. Real
recognition needs a vision model behind a server that holds an API key (for
example a Cloudflare Worker with the key as a secret). Never put a key in the
app itself.

**Assistant (Hub).** `lib/data/assistant.dart`: fixed rules over your own data
(calories left, next planned workout, month-to-month progress, readiness,
streak) plus "I had ..." sentences that open the voice review sheet. Not a
language model; it says so on screen.
