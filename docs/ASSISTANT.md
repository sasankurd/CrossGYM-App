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

# Timers, pain swaps, meal prep

**Workout timers (Train tab, or "Start timer" on a generated WOD).** AMRAP,
EMOM, E2MOM, Tabata, custom intervals and For time (`lib/data/interval_timer.dart`).
Beeps use the browser's Web Audio, voice uses its speech synthesis, and the
screen is kept awake where the browser allows it. Browsers only allow sound
after a tap, so the first beep comes from the Start button. Finishing offers
"Log this workout".

**Pain and soreness (Train tab, under the day).** `lib/data/injury.dart` is a
hand-made table: for each exercise, the muscle it trains and the joints it
loads. Flag a sore area and each exercise in the day that loads it gets a
swap to the first exercise for the same muscle that does not. When nothing in
the app fits, it says so instead of inventing one. Not medical advice.

**Grocery list and meal prep (Fuel tab).** `lib/data/meal_prep.dart`: fixed
meal templates sized to your calorie target, with the same lunch/dinner for two
days in a row so you cook once and eat twice, a combined grocery list in
cooked weights with a rough raw/dry buying hint, and prep steps.

**AMRAP / EMOM blocks (Train tab, grouped-cards button next to Add exercise).**
Pick several exercises, choose AMRAP or EMOM and the minutes, set reps for each,
and they are added to the day as one block card (`lib/data/block.dart`). EMOM
with several moves takes turns, one move per minute. The card has a Start timer
button that opens the matching timer.
