# Floor Count

Pushup counter that uses your front camera to count reps. Lay the phone flat under your chest and start a set, a workout (sets, target reps and a rest timer that progresses when you hit every set) or a weekly max test. Eight pushup types with line drawings, a progression ladder, per-type stats, a daily goal, streaks and gym-rank levels.

Live: https://ammar8bit.github.io/floor-count/

## Cloud save

Your history is also saved to Supabase, so deleting the home screen app no longer loses it. The app still reads from the phone first and works offline; it syncs when it can (after each set, when you leave the app, and when you come back online).

Each phone gets a private sync code, shown under You > Cloud save. Keep it somewhere safe. On a new phone, tap "Use a code from another device" and enter it to bring your history back. The database setup is in `supabase/floorcount_sync.sql`.
