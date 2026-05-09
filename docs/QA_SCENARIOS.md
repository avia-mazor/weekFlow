# QA Scenarios (Stability First)

## Core Scheduling
- Day with overnight block (`23:00-07:00`) + late-night task.
- Full day with rigid event inserted in the middle.
- Task with `canSplit=false` on overloaded day.
- Save My Day on dense schedule with must-do and carry-over.

## Data Freshness / Cache
- Edit task date from day A to day B and verify both days refresh.
- Edit event date from day A to day B and verify both days refresh.
- Update template blocks and verify Home + Today refresh.
- Add/remove habit and verify Home + Today refresh.

## Inbox Lifecycle
- Unscheduled task appears in Inbox.
- Unscheduled habit appears in Inbox.
- Previously unscheduled item gets scheduled and disappears from Inbox.
- Deleting habit clears habit-related inbox entries.

## Home Dashboard
- Home remains compact (summary only, not full timeline screen).
- Must Do uses hard signals (`mustDoToday`, due date, flexibility, priority).
- Carry-over and unscheduled cards reflect latest schedule state.

## Explanations UX
- Rebalance explanation clearly states moved/kept intent.
- Save My Day summary matches actual moved count.

