# Awards and labels without tractor-feed printers

Working notes, 2026-12-02. Not part of the README; pieces may be lifted into it later.

## 1. What the program does today

- `AWArd <div> <places> [event]` prints plain text lines: a division header, an event name, then one line per place (`1st Place (tie) 9.850 Name of Team`). It has no page, font or sheet concept. (`print_award`, `print_awards` in `src/srtprnt.c`.)
- `LABel <div> <places> [event]` and `ALABel <competitor> [event]` print five-line text labels (meet title, host and location, "Name of Team", "Event: place score", division). (`print_label_column`, `print_alabel`.)
- `LABELstyle <columns> <width> <indent>` sets how many labels sit across a line, the character width of each, and the left indent. All three are counted in characters, not inches.
- `SETup <type> <top margin> <lines> <page> <cols> <cond> <std>` is the old printer setup. Type 0 is tractor feed, type 1 is single sheets. With sheets, the engine prints `top margin` blank lines at the top of each page, `lines` blank lines between labels, and counts labels per page to skip to a new sheet. The default is tractor feed.
- `skip` (labels already used on the first sheet) is handled by printing five blank lines per skipped label.
- With the tractor default, the program prints "Align printer press enter key" before labels and waits.
- Output goes through `open_printer`, which for the name `printer` pipes text to `lpr` with Letter, portrait, 17 characters per inch, 9 lines per inch and fixed margins. On the iPad the engine hands the text file to the system print sheet as plain text.

Consequences: the label grid is whatever the printer's text filter happens to produce. It cannot be matched to an Avery sheet, cannot be aligned to within a fraction of an inch, and uses one monospaced font. Awards cannot be printed as certificates.

## 2. Printer and label facts (Epson ET-3850)

Research from retailer Q&A, Epson support answers and Avery pages; nothing was tested on the printer.

- **Long paper:** printable range of 3.5" x 5" up to 8.5" x 47", with a user-defined size created in the driver. Width stops at 8.5". The sources conflict on the maximum length; confirm in Epson's User's Guide, "Paper Specifications", before relying on 47".
- **Feeding:** the paper cassette only. The ET-3850 has no rear paper feed.
- **Paper weight:** supported stock tops out at 27 lb (100 g/m2); heavier stock risks feed problems.
- **Envelopes:** up to 10 in the cassette, with "Short Grain Paper" chosen in the driver's extended settings.
- **Labels:** Epson states it has not tested Avery labels on the ET-3850. Avery's help page for Epson printers covers other models and notes that Epson's U-turn paper path can pull sheets irregularly; feed one sheet at a time if it does.
- **Avery name badge products** (8.5" x 11" sheets, inkjet and laser): name badge labels 2 1/3" x 3 3/8" (5395, 8 per sheet; colored-border version template 5095); badge inserts 3" x 4" (5392, 6 per sheet) and 2 1/4" x 3 1/2" (5390, 8 per sheet). Pigment ink or laser gives the best water resistance.
- **Awards:** the search found no Avery award-certificate product; certificates would simply be plain or pre-printed certificate stock.

Sources:
- ET-3850 User's Guide: https://files.support.epson.com/docid/cpd6/cpd60203/helpcontents.html
- Best Buy ET-3850 Q&A: https://www.bestbuy.com/site/questions/epson-ecotank-et-3850-all-in-one-supertank-inkjet-printer-white/6470010?page=18
- Epson ET-3850 FAQ: https://epson.com/faq/SPT_C11CJ61204~faq-00007f4-et3850u
- Avery help, Epson printers: https://www.avery.com/help/article/help-with-epson-printers
- Avery name badge labels 5395: https://www.avery.com/help/article/avery-adhesive-name-badges-2-and-1-3-inch-x-3-and-3-8-inch-white

## 3. Sketch: an Avery-grid version

Not built. Nothing here is committed to.

**Idea.** Stop printing text lines for labels and awards. Draw each label or certificate at a real position on a real page, and send the page to the system printer as a PDF.

**Where the drawing lives.** In the C engine, which already runs the same way on the Mac and the iPad. A small PDF writer (text only, built-in Helvetica and Times, rectangles for test outlines) is a few hundred lines and needs no libraries. The Mac then sends the file to `lpr`; the iPad gives the file to the system print sheet as a PDF item instead of plain text. Both platforms get the same output.

**Sheet and grid model.** A layout is: page size, columns, rows, label width and height, left and top margin, and the distance from one label to the next. A table of presets, keyed by Avery product number, supplies these; a custom entry takes them from the command line. The preset values must be copied from Avery's published templates, not guessed. For the products above, the grids are 2 x 4 (5395, 5390) and 2 x 3 (5392) on Letter.

**Commands.**
- A new layout command picks the preset or a custom grid and the page size (Letter by default, any width up to 8.5" and length the printer takes for long paper).
- `LABel`, `ALABel` and `skip` keep working as they do, but fill the grid; `skip` skips grid cells instead of printing blank lines.
- `LABELstyle` and the old `SETup` tractor settings stay for text-mode output (and for the file option), so old scripts are not broken.
- `AWArd` gets a page mode: one award per certificate-sized area (full page, half page or banner strip), with large type for the name and place, and the meet title and date. The existing text list stays as the default.

**Fitting text.** Each line is scaled down in steps until it fits the label width; long "name of team" lines wrap rather than run off.

**Calibration.** A test print draws the grid outlines and numbers on plain paper. Hold it over a label sheet to check alignment. A horizontal and vertical offset setting, remembered between runs, corrects printer drift. The printer driver must be set to print at actual size, with no scaling.

**Long paper.** The page size is a setting, so a long strip can be a page for the award text. The ET-3850's user-defined size must be created in its driver; the program cannot do that for the user.

**Order of work.**
1. The PDF writer and a test-grid page, tested on plain paper on the Mac.
2. The preset table and label filling, with `skip`.
3. Offsets and the calibration page.
4. Award pages.
5. iPad PDF printing, then help text and README.

**Open questions for Tim.**
- Which labels are actually used at meets, and are Avery product numbers needed beyond the three above?
- Which paper sizes for awards (certificates, strips, anything long)?
- Keep tractor-feed text output as an option, or retire it?
- Test with a real label sheet on the ET-3850 early; Epson has not vouched for labels on that model.
