# EZScore2 2.0

At the prompt, backspace, arrow keys and command history (up/down)
work as in any modern shell; they are provided by macOS libedit.

EZScore2 — gymnastics scoring for personal computers. Copyright (c) 1993
Tim McCoy. Originally written for Amiga, MS-DOS, Macintosh, HP-UX and
SunOS; this directory is the June 2026 restoration for modern macOS.

## What it can score

EZScore2 scores any competition where each entrant gets a number score in
a fixed set of events and the highest total wins. Per-event ranks, team
totals and tie handling are built in.

Good fits: judged sports (gymnastics, diving, cheer and dance), target and
shooting sports, bowling and golf-style rounds (entered so that higher is
better), judged tasting and showing contests (BBQ, chili, baking, wine,
fairs, livestock, dog and horse shows), talent shows, pageants, marching
band, debate and speech meets, science fairs, and quiz or trivia nights.

How it maps:

- **Divisions** are classes: age group, level or discipline.
- **Teams** are clubs, countries or schools.
- **Events** are rounds, judges or judging categories (up to 10 per meet).
- **Custom** is a free ID for each competitor, such as a licence or bib number.

Limits: every competitor in a meet shares the same events; higher scores
win; there are no brackets, head-to-head matches, advance-to-finals rounds,
handicaps, time entry or event weighting.

## What was restored

The original `ezscore2.c` (the main module: `main()`, the command loop,
all global variable definitions and about 20 support functions) was lost
with the Trinity volume. Five of the six original modules survived and
compile unchanged:

| File | Role |
|------|------|
| `src/editcmd.c` | per-line edit command dispatcher (`c d e t x # ?`) |
| `src/keyword.c` | all long-form keyword commands |
| `src/sendhelp.c` | help file loader and display |
| `src/ezstat.c` | statistics (mean, mode, median, deviation) |
| `src/srtprnt.c` | sorting, reports, awards, labels, file save/load |

`src/ezscore2.c` is a reconstruction. Every function signature came from
the surviving `ezscore2.h`; every global variable type came from
`ezscore2.ext`; behavior was inferred from call sites in the surviving
modules. The data file format was recovered exactly from
`update_output()` in `srtprnt.c`. `ezscore2.hlp` (also lost) was rebuilt
in the format `process_help()` expects.

## Build and run

    make
    ./ezscore2 [datafile]

## Install as a Mac app

    make install

builds `EZScore2.app` and copies it to `/Applications`. Double-clicking
it opens a native window: program output in a scrolling pane, a command
field at the bottom (up/down arrows recall history). No Terminal is
involved. The scoring engine runs in `~/.EZScore2`, which is
created if needed and is where meet files live. The help file ships
inside the bundle and is found automatically. Closing the window sends
`quit` to the engine first, so the save-your-changes question appears
in the window when scores are unsaved.

Try, inside the program:

    < tests/meet.ez      load the sample meet
    help                 list all commands
    division 1 -all      standings for division 1, every event
    award 1 3            top-3 award standings
    final report.txt     write the meet report
    quit

## Known reconstruction notes

- Hand-entered score lines are `<comp#> <score> [score ...]`; each score
  goes to the competitor's next event. The original syntax for this is
  not recoverable and may have differed.
- `stcompare()` in the surviving `ezstat.c` compared pointers rather
  than values (an original 1993 bug), making the mode/median statistics
  unreliable; fixed in r2.
- Default printer name remains `lpt1` (output simply goes to a file of
  that name on macOS).  The name `printer` is special: `PRInt on`
  (or `printername printer` to make it the default) pipes print output
  to the macOS print spooler formatted for 8.5 x 11 portrait pages --
  e.g. `PRInt on` / `coach 1` / `PRInt off`, or
  `final printer`, `roster printer`.  Pages print when the job closes.
  `printername <queue>` selects a system print queue by name, spelled loosely
  (`printername ET-3850`); `printername -list` shows the queues. Then
  `print on`, the report command, and `print off` prints it.
- A meet is a SQLite database (`.ez2`); a `.ez2` may also be plain text in
  the old command format, which is how templates are saved. `SAVe [file]` and `REAd <file>`
  (also `>` and `<`) keep meets in `~/.EZScore2` unless a path is given;
  `REAd` tries `.ez2`, then the old text `.ez`. Reading a text meet saves
  it at once as a `.ez2` of the same name. After a read, `save` alone (and
  the quit prompt) saves into that database; with none, `save` asks for
  a name. A name ending `.ez` writes the old text format. `SAVe <name>`
  makes that database the one later saves go to.
- `EXPort -template [file]` writes the setup a template holds (no competitors or scores) to
  the named file; with no name it shows the template in use, or, if none is defined, the setup
  that could be saved as one.
- `FOPen [-APPend] <file>` echoes (`-APPend` adds to an existing file instead of replacing it) report output to a file and `FCLose` closes it (they replace `OPEn` and
  `CLOse`; the printer is `PRInt`). The `d`, `t` and `e` listings are echoed to the file too.
- The `t` listing shows each team's coach (the third item of `t <#> "name" "coach"`).
- `CUSTOMno` is now `CUStom` (up to 6 letters and digits); `CATfile` is removed; `BREak` alone toggles.
- `FINAL` prints every division that has any score, not only those with an all around.
- `VISible` is replaced by `HIDe` and `UNHIDe` (each takes `-all`, `d`, `t` or competitor numbers; `HIDe ?` lists what is hidden).
- Text that is not a command (`Cora`) or a lone number (`111`) is searched for, as `/ Cora`.
- `PURGE` and `QUIT` offer to save after any change to the meet: competitors, divisions, teams, events, scores or settings.
- `PRInt` with no argument switches printing on or off; `PRInt on|off [file]` sets it.
- `AUTOhelp` with no argument switches the automatic help after command errors on or off; `AUTOhelp on|off` sets it.
- `ROSter [-COLumns n] [-TOGether] [file]` lists a team by team roster on the screen (and the printer
  while `PRInt` is on), or into a file. `-COLumns n` sets 1 to 8 columns; on paper the
  default is as many as fit the page, and long rosters continue on more pages.
  `-TOGether` starts a team in the next column when it would not fit in the space left,
  so a team that fits in one column is never split.
- `BACKup [file]` writes a copy of the meet to a `.bak` file (a bare name goes to
  `~/.EZScore2`; no name uses the working file's name). The working file does not
  change; rename the `.bak` to `.ez2` to open it. Replaces `WRITe`.
- `EXPort -text [-NOSCores] [-NOSEtup] <file>` writes the meet as plain,
  editable text (setup, competitors, scores); name it `.ez2` to open it with
  `REAd`. `-NOSCores` drops the scores and `-NOSEtup` drops the setup; with both
  you get a competitors-only roster to load with `<` onto a meet started from a
  template. Plain `EXPort <file>` is still the tab-separated table.
- `MATches` lists every saved meet in `~/.EZScore2` with the time it was last
  saved (`yymmdd:hhmmss`), its competitor count and title, marking the one you are working in; `REAd <name>` opens one.
- `TEMplate <file>` starts a new meet from a template: any meet file
  (`.ez2` or `.ez`), normally one saved without competitors, looked up in
  `~/.EZScore2/templates` first. Its events, divisions, teams, competitor
  format, aliases, title and high score come with it, the template file is
  never changed by using it, and the first `save` asks for a new name.
  `TEMplate` alone prints the template in use or, if none is defined, says so and lists the
  templates available; `TEMplate -list` always lists them (marking the one
  in use). `TEMplate -save <name>` makes a template from the current
  meet's setup as a plain text file with the `.ez2` extension that any text
  editor can change (never its competitors or scores); with no name it
  updates the template in use, after confirmation. `TEMplate -forget`
  releases the template in use, so none is defined; `TEMplate -delete <name>` deletes a template file after
  confirmation. The saved meet records the template's name. While a
  template is in use, `REAd` and `<` load a file normally: its setup
  overrules the template's where they differ, and `TEMplate -save` then
  updates the template from the current setup.
- The whole output pane can be copied to the clipboard with Edit > Copy All
  Output (Option-Command-C), and any part of it can be selected with the
  mouse and copied with Command-C.
- Several commands can be typed on one line, separated by `;` (for example
  `t 1 ; t 2 ; method`). A `;` inside quotes is part of the text. Each
  command runs as if typed alone, so an error in one doesn't stop the rest,
  and `quit` ends the line.
- Starting a second EZScore2 in the same directory warns that the data
  file is in use (a lock on `.ezscore2.lock`, released automatically
  when the first one ends, however it ends).
