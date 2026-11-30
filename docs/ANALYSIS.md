# Progress analysis

Hub card and full screen that compare strength progress month by month, or whole years (Months / Years switch, any two periods).

- Source: sets ticked during **Start workout**. Finishing stores each
  exercise's completed (reps, kg) sets on the workout log (`ex` in JSON).
  Older logs and plain "Complete" taps have no sets and are not counted.
- Volume = reps x kg summed over sets. Estimated 1RM = kg x (1 + reps / 30)
  (Epley). Per exercise: top weight, volume and est. 1RM, before vs after.
- Verdict per exercise: Progressing, Holding, Slipping, or Not enough data.
- The written analysis is fixed rules over those numbers (`lib/data/analysis.dart`).
  It is **not** a live AI model. A real model would need a backend (see BACKEND.md).
- "Preview with sample data" shows made-up history, clearly labelled.

Train tab: a day's exercise list is hidden behind "Show exercises (N)"; the
day's session type sits under its name (tap to change).
