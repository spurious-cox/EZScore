# Scope: time entry and mark-to-points conversion

Goal: enter raw marks (10.62 s, 4:32.0, 7.48 m) and have EZScoring convert them to points
per event, so a decathlon runs natively. Today scores are plain numbers (`accept_scores`,
`scoring.c`), the `e` line carries only a name, and the highest score wins.

## Design (recommended)

1. **Event scoring clause** on the `e` line, optional, so every existing meet and template loads unchanged:
   `e 1 "100m" time 25.4347 18 1.81`  (also `jump` = cm, `throw` = m; no clause = plain points as now).
   Points = INT(A*(B-T)^C) for time, INT(A*(D-B)^C) for jump/throw (0 when the bracket is <= 0).
2. **Mark parser** `parse_mark(kind, text, &value)`: time takes `ss.s`, `m:ss.s`, `h:mm:ss.s`;
   jump/throw take decimals. Rejects negative, zero (unless DNF), non-numbers. `DNF`/`DNS`/`NM` = 0 points.
3. **Entry sites** all route through it when the event has a clause: `accept_scores` (c lines, files),
   typed `<comp#> <mark> ...` (`scoring.c` ~460-520, the `[judges]` form is refused for marks), `score`.
4. **Storage: the stored value is what was typed; points are derived when loaded.**
   In memory `scores[]` keeps POINTS, so ranking, ties, all-around, team totals, labels and the
   highscore range check (35 CSCORE + 13 SCSCORE + 6 DSCORE uses) stay untouched; a parallel
   `marks[]` holds the raw mark. Files store marks (text `c` line; SQLite `scores.score`);
   `events` table gains kind, a, b, c. Constants live with the event, so editing them re-scores.
5. **Display**: points everywhere by default (existing column widths). New `marks on|off`
   setting shows `10.62 (947)` in listings; times print as `m:ss.s`. `colw`/`data_width` in
   `srtprnt.c` and `labels.c` need the wider cell.
6. **Direction**: converted events are higher-is-better, so `lowscore` is not needed for them
   and is left alone.
7. **Presets (optional)**: `e 1 "100m" dec100` expands to the verified decathlon constants.

## Touch list
`editcmd.c` (event define/parse), `scoring.c` (entry, rank_score, totals), `meettext.c`,
`meetdb.c` (schema + load/save), `meetfile.c`, `templates.c`, `srtprnt.c` + `labels.c` (widths),
`keyword.c` (help text, `export`, `marks`), `ezscoring.hlp`, README, tests, decathlon template
and example rewritten with raw marks, iPad sync. Mac and iPad GUIs drive engine commands, so
no GUI code changes expected (confirm in `Engine.swift`).

## Estimate (focused work, with tests)
- Mark parsing and entry paths: 0.5-1 day
- Event clause in text, SQLite and templates, with backward compatibility: 1 day
- Display, widths, `marks` setting, time formatting: 1-1.5 days
- Help, README, tests, template/example, iPad sync and device test: 1 day
Total about 4-5 days. Biggest risk is column widths in reports and labels; second is
old-file compatibility (covered by keeping the clause optional and adding tests).

## Phasing
1. Entry + conversion + points display (marks stored and exported). Usable decathlon.
2. `marks on` display and time formatting.
3. Presets.

## Decisions for Tim
- Jumps: enter in meters (7.48) and convert to cm internally, or enter cm? (Recommend meters.)
- Show marks beside points by default, or points only until `marks on`?
- Markers for DNF, DNS and no-mark: accept all three?
- Equal points tie as today (competition ranking) - confirm.
