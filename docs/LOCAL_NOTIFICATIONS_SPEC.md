# Local Notifications Spec

## Goals
- Keep notifications useful and low-noise.
- Preserve clear separation from in-app hints and encouragement messages.

## Layer Separation
- `in_app_messages`: shown only inside app UI (Home cards).
- `local_notifications`: OS-level scheduled notifications.
- `encouragements`: achievement-based reinforcement text (in-app by default).

## Default Policy
- Default: `off` (user opt-in required).
- Allowed categories:
  - `nextBlock`
  - `mustDoReminder`
  - `endOfDaySummary`
- Daily cap: `3` notifications/day.
- Quiet hours: `22:00`-`07:00`.

## Trigger Rules
- `nextBlock`: at `10` minutes before next scheduled block.
  - Skip if app opened in the last 10 minutes.
- `mustDoReminder`: once in afternoon if must-do items remain.
  - Suggested window: `16:00-18:00`.
- `endOfDaySummary`: once around `20:30-21:30`.
  - Include completion + optional action to open app.

## Blocking Rules
- Never notify during quiet hours.
- Never exceed daily cap.
- No duplicate same-category notification within 90 minutes.
- Do not notify on every micro schedule change.

## Personalization (Later)
- Per-category toggles.
- Weekend profile.
- Adaptive timing based on open/completion patterns.

