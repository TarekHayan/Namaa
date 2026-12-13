# Quickstart: checking Projects (011)

## Commands

```bash
dart run build_runner build --delete-conflicting-outputs
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
supabase start -x mailpit && supabase test db
flutter test integration_test/projects_flow_test.dart -d windows
```

While the owner is still asking for UI edits, run format and analyze only. Run the full suite once
after their last edit.

## Scenarios

| # | Do | See | Proves |
|---|---|---|---|
| 1 | Make a project with a name only, add 2 branches and 4 tasks by title | done in under 1 minute | SC-002 |
| 2 | From the projects list, tick a task inside a branch | 3 taps or fewer | SC-001 |
| 3 | Finish every task, then reopen one | branch and project finish, then return | FR-005 to FR-007 |
| 4 | Leave one branch empty | the project stays unfinished | edge case |
| 5 | Date a project task today and tick it on Home | finished in the project; +20 once | FR-017, FR-020 |
| 6 | Look in «الكل», «المكتملة» and the matrix | no project tasks | FR-017 |
| 7 | Pick a project task in Focus and finish a session | counted on that task | FR-018, FR-019 |
| 8 | Turn a map of 100 ideas into a project | names, order, notes and states all there | SC-004 |
| 9 | On a pair, tick, add, rename, move and delete on each side | the other side matches | SC-003 |
| 10 | Edit both sides on two devices offline, then reconnect, 10 times | no duplicates, nothing silently lost | SC-006 |
| 11 | Finish and reopen one task 10 times from different pages | one award | SC-005 |
| 12 | Delete the project of one pair, and the map of another | the other side stays whole | FR-028 |
| 13 | Update an app that has maps linked to tasks, and tasks with steps | every idea and task there, no link, no steps | SC-008, FR-029a |
| 14 | Tick a task, a branch's last task, a project's last task, with music on | three different sounds, one at a time; the music goes on | FR-012b |
| 15 | Sign in as another user | no project visible or writable | SC-007 |

Scenarios 1, 2 and 14, and the look and motion, are the owner's to judge on the iPhone and Windows.
