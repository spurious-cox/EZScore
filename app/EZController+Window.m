/*****************************************************************************
/*
/*                    E Z S C O R E   G U I   ( m a c O S )
/*
/*       COPYRIGHT (c) 1993 Tim McCoy,  All rights reserved.
/*
/*   2.4-r12: native Cocoa window for EZScoring.  The window shows the
/*   program output in a scrolling monospaced view with a command field
/*   below it.  The original C engine runs unmodified as a subprocess
/*   (Contents/Resources/ezscoring) working in ~/.EZScoring (2.4-r19;
/*   formerly ~/Documents/EZScoring).
/*   Up and down arrows in the command field recall the last 100 commands, kept between launches.
/*   2.4-r13: standard menu bar.  File Open/Save drive the engine's
/*   '<' and '>' commands; the Help menu is built from ezscoring.hlp and
/*   choosing a topic prints that command's instructions in the window.
/*
/*****************************************************************************/


#import "EZController.h"

@implementation EZController (Window)
/* the program's mark (Tim's image, used as supplied) as a view of the given size */
- (NSImageView *)markViewWithSize:(CGFloat)size
  {
  NSString *path = [[NSBundle mainBundle] pathForResource:@"EZScoringMark" ofType:@"jpg"];
  NSImage *img = [[NSImage alloc] initWithContentsOfFile:path];
  NSImageView *v = [[NSImageView alloc] initWithFrame:NSMakeRect(0, 0, size, size)];
  v.image = img;
  v.imageScaling = NSImageScaleProportionallyUpOrDown;
  return v;
  }

/* tab stops every 8 characters, as in a terminal, so tabbed engine output lines up */
- (NSParagraphStyle *)tabStyle
  {
  NSMutableParagraphStyle *ps = [[NSMutableParagraphStyle alloc] init];
  CGFloat w = [@"M" sizeWithAttributes:@{ NSFontAttributeName : [self mono] }].width;
  ps.tabStops = @[];
  ps.defaultTabInterval = 8.0 * w;
  return ps;
  }

- (NSFont *)mono
  {
  if (self.fontSize < 9)
    {
    CGFloat saved = [[NSUserDefaults standardUserDefaults] floatForKey:@"fontSize"];
    self.fontSize = (saved >= 9 && saved <= 36) ? saved : 13.0;
    }
  return [NSFont monospacedSystemFontOfSize:self.fontSize weight:NSFontWeightRegular];
  }

/*****************************************************************************
/*  menu construction
/*****************************************************************************/

/* Edit > Copy All Output (Option-Command-C): the whole output pane to the clipboard */
- (void)copyAllOutput:(id)sender
  {
  NSPasteboard *pb = [NSPasteboard generalPasteboard];
  [pb clearContents];
  [pb setString:self.output.string forType:NSPasteboardTypeString];
  }

/* text size: \u2318+ and \u2318- (and \u2318= and \u23180 for the default); the size is remembered */
- (void)setTextSize:(CGFloat)size
  {
  self.fontSize = MAX(9.0, MIN(36.0, size));
  [[NSUserDefaults standardUserDefaults] setFloat:(float) self.fontSize forKey:@"fontSize"];
  NSFont *f = [self mono];
  self.input.font = f;
  self.output.font = f;
  [self.output.textStorage addAttribute:NSFontAttributeName value:f
                                  range:NSMakeRange(0, self.output.textStorage.length)];
  [self.output.textStorage addAttribute:NSParagraphStyleAttributeName value:[self tabStyle]
                                  range:NSMakeRange(0, self.output.textStorage.length)];
  [self placeEntry:self.termMode];
  [self.output scrollRangeToVisible:NSMakeRange(self.output.string.length, 0)];
  }

/* TERMinal TOP | BOTTOM | DETACH: where the command field sits.  It is a   */
/* docked strip above or below the output, or the only item of a floating  */
/* panel; the choice is remembered.                                        */
- (void)placeEntry:(NSString *)mode
  {
  NSView  *content = self.window.contentView;
  NSRect   cb = content.bounds;
  CGFloat  h = ceil(self.fontSize * 1.25) + 13;
  CGFloat  bh = 28;                                     /* the button row under the field */
  BOOL     hadFocus = (self.input.window.firstResponder == self.input.currentEditor) ||
                      self.input.window.firstResponder == self.input;

  if (![@[@"top", @"bottom", @"detach"] containsObject:mode])
    mode = @"top";
  self.termMode = mode;
  if (![mode isEqualToString:@"detach"])
    self.dockMode = mode;
  [[NSUserDefaults standardUserDefaults] setObject:self.termMode forKey:@"termMode"];
  [[NSUserDefaults standardUserDefaults] setObject:self.dockMode forKey:@"dockMode"];
  [self.input removeFromSuperview];
  [self.bar removeFromSuperview];
  [self.ctl removeFromSuperview];
  CGFloat  cw = self.ctl.frame.size.width;
  if ([mode isEqualToString:@"detach"])
    {
    if (!self.entryPanel)
      {
      self.entryPanel = [[NSPanel alloc]
          initWithContentRect:NSMakeRect(0, 0, 640, h + 16 + bh)
                    styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                              NSWindowStyleMaskResizable | NSWindowStyleMaskUtilityWindow
                      backing:NSBackingStoreBuffered defer:NO];
      self.entryPanel.title = @"EZScoring Command";
      self.entryPanel.floatingPanel = YES;
      self.entryPanel.hidesOnDeactivate = NO;
      self.entryPanel.releasedWhenClosed = NO;
      self.entryPanel.delegate = self;
      if (![self.entryPanel setFrameUsingName:@"EZScoringEntry"])
        { /* first time: just below the main window */
        NSRect mf = self.window.frame;
        [self.entryPanel setFrameOrigin:NSMakePoint(mf.origin.x, MAX(0, mf.origin.y - h - 56))];
        }
      [self.entryPanel setFrameAutosaveName:@"EZScoringEntry"];
      }
    self.entryPanel.contentMinSize = NSMakeSize(MAX(320, self.barWidth + 16), h + 16 + bh);
    self.entryPanel.contentMaxSize = NSMakeSize(4000, h + 16 + bh);
    { /* it opens as wide as the output window, lined up with its left edge (still adjustable) */
    NSRect mf = self.window.frame;
    NSRect pf = self.entryPanel.frame;
    [self.entryPanel setContentSize:NSMakeSize(MAX(cb.size.width, self.barWidth + 16), h + 16 + bh)];
    pf = self.entryPanel.frame;
    [self.entryPanel setFrameOrigin:NSMakePoint(mf.origin.x, pf.origin.y)];
    }
    NSRect pb = self.entryPanel.contentView.bounds;
    self.input.frame = NSMakeRect(8, bh + 8, pb.size.width - 16 - cw - 6, h);
    self.input.autoresizingMask = NSViewWidthSizable;
    [self.entryPanel.contentView addSubview:self.input];
    self.ctl.frame = NSMakeRect(pb.size.width - cw - 8, bh + 8, cw, h);
    self.ctl.autoresizingMask = NSViewMinXMargin;
    [self.entryPanel.contentView addSubview:self.ctl];
    self.bar.frame = NSMakeRect(0, 0, pb.size.width, bh);
    self.bar.autoresizingMask = NSViewWidthSizable;
    [self.entryPanel.contentView addSubview:self.bar];
    self.scrollView.frame = cb;
    [self.entryPanel makeKeyAndOrderFront:nil];
    }
  else
    {
    [self.entryPanel orderOut:nil];
    BOOL top = [mode isEqualToString:@"top"];
    CGFloat inputY = top ? cb.size.height - h - 8 : bh + 8;
    self.input.frame = NSMakeRect(8, inputY, cb.size.width - 16 - cw - 6, h);
    self.input.autoresizingMask = NSViewWidthSizable | (top ? NSViewMinYMargin : NSViewMaxYMargin);
    [content addSubview:self.input];
    self.ctl.frame = NSMakeRect(cb.size.width - cw - 8, inputY, cw, h);
    self.ctl.autoresizingMask = NSViewMinXMargin | (top ? NSViewMinYMargin : NSViewMaxYMargin);
    [content addSubview:self.ctl];
    self.bar.frame = NSMakeRect(0, top ? inputY - bh : 0, cb.size.width, bh);
    self.bar.autoresizingMask = NSViewWidthSizable | (top ? NSViewMinYMargin : NSViewMaxYMargin);
    [content addSubview:self.bar];
    self.scrollView.frame = NSMakeRect(0, top ? 0 : h + 16 + bh, cb.size.width, cb.size.height - h - 16 - bh);
    }
  if ([mode isEqualToString:@"detach"])
    self.scrollView.frame = cb;
  for (NSView *v in self.input.subviews)                /* keep the mark centred in the field */
    if ([v isKindOfClass:[NSImageView class]])
      v.frame = NSMakeRect(6, (h - 20) / 2, 20, 20);
  [self.input.window makeFirstResponder:self.input];
  (void)hadFocus;
  [self.output scrollRangeToVisible:NSMakeRange(self.output.string.length, 0)];
  }

/* the button row under the command field: the same buttons as the iPad version */
- (void)buildBar
  {
  NSArray *items = @[ @"<", @">", @"?", @"help", @"d", @"t", @"e", @"info", @"save", @"rotate",
                      @"|", @"Import…", @"Export", @"Clear" ];
  NSView  *bar = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 900, 28)];
  CGFloat  x = 8;

  for (NSString *t in items)
    {
    if ([t isEqualToString:@"|"])
      {
      NSBox *sep = [[NSBox alloc] initWithFrame:NSMakeRect(x + 6, 6, 1, 16)];
      sep.boxType = NSBoxSeparator;
      [bar addSubview:sep];
      x += 14;
      continue;
      }
    SEL act = @selector(quickCommand:);
    if ([t isEqualToString:@"<"] || [t isEqualToString:@">"])
      act = @selector(fillCommand:);
    else if ([t hasPrefix:@"Import"])
      act = @selector(importMeetFile:);
    else if ([t isEqualToString:@"Export"])
      act = @selector(exportMenu:);
    else if ([t isEqualToString:@"Clear"])
      act = @selector(clearOutput:);
    NSButton *b = [NSButton buttonWithTitle:t target:self action:act];
    b.bezelStyle = NSBezelStyleRounded;
    b.controlSize = NSControlSizeSmall;
    b.font = [NSFont systemFontOfSize:[NSFont smallSystemFontSize]];
    b.refusesFirstResponder = YES;                      /* the cursor stays in the command field */
    [b sizeToFit];
    CGFloat w = MAX(b.frame.size.width, 32);
    b.frame = NSMakeRect(x, 3, w, 22);
    [bar addSubview:b];
    x += w + 4;
    }
  self.barWidth = x + 4;
  self.bar = bar;

  { /* history arrows and Send, right of the command field */
  NSView *ctl = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 138, 30)];
  NSArray *names = @[ @"arrow.up", @"arrow.down" ];
  for (int i = 0; i < 2; i++)
    {
    NSButton *b = [NSButton buttonWithImage:[NSImage imageWithSystemSymbolName:names[(NSUInteger) i]
                                                      accessibilityDescription:(i ? @"Next command" : @"Previous command")]
                                     target:self action:@selector(historyButton:)];
    b.tag = i ? 1 : -1;
    b.bezelStyle = NSBezelStyleRounded;
    b.refusesFirstResponder = YES;
    b.frame = NSMakeRect(i * 36, 1, 34, 28);
    [ctl addSubview:b];
    }
  NSButton *send = [NSButton buttonWithTitle:@"Send" target:self action:@selector(sendButton:)];
  send.bezelStyle = NSBezelStyleRounded;
  send.bezelColor = [NSColor controlAccentColor];
  send.refusesFirstResponder = YES;
  send.frame = NSMakeRect(76, 1, 62, 28);
  [ctl addSubview:send];
  self.ctl = ctl;
  }
  }

- (void)refocusInput
  {
  [self.input.window makeFirstResponder:self.input];
  }

/* a button that sends its own label as a command */
- (void)quickCommand:(NSButton *)b
  {
  [self submitCommand:b.title];
  [self refocusInput];
  }

/* < and > put "< " or "> " in the command field for a file name to be typed */
- (void)fillCommand:(NSButton *)b
  {
  self.input.stringValue = [b.title stringByAppendingString:@" "];
  [self refocusInput];
  NSText *ed = [self.input currentEditor];
  ed.selectedRange = NSMakeRange(ed.string.length, 0);
  }

- (void)clearOutput:(id)sender
  {
  self.output.string = @"";
  [self refocusInput];
  }

- (void)termTop:(id)sender    { [self placeEntry:@"top"]; }

- (void)termBottom:(id)sender { [self placeEntry:@"bottom"]; }

- (void)termDetach:(id)sender { [self placeEntry:@"detach"]; }

/* the TERMinal command, run here because it is about this window; returns YES if handled */
- (BOOL)terminalCommand:(NSString *)line
  {
  NSArray *w = [[line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]]
                componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
  NSString *cmd = [w.firstObject lowercaseString];
  if (cmd.length < 4 || ![@"terminal" hasPrefix:cmd])
    return NO;
  NSMutableArray *args = [NSMutableArray array];
  for (NSString *s in w)
    if (s.length && s != w.firstObject)
      [args addObject:s.lowercaseString];
  if (args.count == 0)
    {
    [self appendOutput:[NSString stringWithFormat:@"The command field is %@.  TERMinal TOP|BOTtom|DETach moves it.\n",
        [self.termMode isEqualToString:@"detach"] ? @"detached (a floating window)" :
        [NSString stringWithFormat:@"at the %@", self.termMode]]];
    return YES;
    }
  NSString *a = args[0];
  if (a.length >= 1 && [@"top" hasPrefix:a])
    [self placeEntry:@"top"];
  else if (a.length >= 3 && [@"bottom" hasPrefix:a])
    [self placeEntry:@"bottom"];
  else if (a.length >= 3 && [@"detach" hasPrefix:a])
    [self placeEntry:@"detach"];
  else
    [self appendOutput:@"TERMinal TOP | BOTtom | DETach\n"];
  return YES;
  }

- (void)textBigger:(id)sender  { [self setTextSize:self.fontSize + 1]; }

- (void)textSmaller:(id)sender { [self setTextSize:self.fontSize - 1]; }

- (void)textActual:(id)sender  { [self setTextSize:13.0]; }

/* the mark in the centre of the title bar, the copyright at its far right */
- (void)addTitleBarMarks
  {
  NSView *tb = [self.window standardWindowButton:NSWindowCloseButton].superview;
  if (!tb)
    return;
  NSImageView *mark = [self markViewWithSize:22];
  mark.frame = NSMakeRect((tb.bounds.size.width - 22) / 2, (tb.bounds.size.height - 22) / 2, 22, 22);
  mark.autoresizingMask = NSViewMinXMargin | NSViewMaxXMargin | NSViewMinYMargin | NSViewMaxYMargin;
  [tb addSubview:mark];

  NSTextField *cr = [NSTextField labelWithString:@"Copyright \u00a9 1993, 2026 Tim McCoy"];
  cr.font = [NSFont systemFontOfSize:11];
  cr.textColor = [NSColor secondaryLabelColor];
  [cr sizeToFit];
  cr.frame = NSMakeRect(tb.bounds.size.width - cr.frame.size.width - 14,
                        (tb.bounds.size.height - cr.frame.size.height) / 2,
                        cr.frame.size.width, cr.frame.size.height);
  cr.autoresizingMask = NSViewMinXMargin | NSViewMinYMargin | NSViewMaxYMargin;
  [tb addSubview:cr];
  }

/* show the splash over the window: at startup, and for the unpublished 'sleep' command */
- (void)showSplash
  {
  NSView *content = self.window.contentView;
  if (!self.splash)
    {
    self.splash = [[SplashView alloc] initWithFrame:content.bounds];
    self.splash.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    self.splash.wantsLayer = YES;
    NSString *path = [[NSBundle mainBundle] pathForResource:@"Splash" ofType:@"webp"];
    self.splash.art = path ? [[NSImage alloc] initWithContentsOfFile:path] : nil;
    __weak EZController *me = self;
    self.splash.onDismiss = ^{ [me dismissSplash]; };
    [content addSubview:self.splash positioned:NSWindowAbove relativeTo:nil];
    }
  else if (!self.splash.hidden && !self.splashFading)
    return;
  self.splash.first = !self.splashSeen;
  self.splash.needsDisplay = YES;
  self.splashFading = NO;
  self.splash.alphaValue = 0;
  self.splash.hidden = NO;
  [NSAnimationContext runAnimationGroup:^(NSAnimationContext *c) {
      c.duration = 1.0;
      [[self.splash animator] setAlphaValue:1];
    } completionHandler:nil];
  [self.window makeKeyAndOrderFront:nil];
  [self.window makeFirstResponder:self.splash];
  }

/* after 'quit': show the splash with Goodbye, hold it, fade the whole window out over   */
/* the last second (3 seconds in all), then close the program                          */
- (void)goodbyeThenTerminate
  {
  if (self.goodbyeStarted)
    return;
  self.goodbyeStarted = YES;
  self.input.enabled = NO;
  [self.entryPanel orderOut:nil];
  [self showSplash];                      /* fades in over one second */
  self.splash.goodbye = YES;
  self.splash.needsDisplay = YES;
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t) (2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *c) {
        c.duration = 1.0;
        [[self.window animator] setAlphaValue:0];
      } completionHandler:^{ [NSApp terminate:nil]; }];
    });
  }

/* a click or key press: fade the splash out slowly, then put the cursor back in the command field */
- (void)dismissSplash
  {
  if (!self.splash || self.splash.hidden || self.splashFading)
    return;
  self.splashFading = YES;
  self.splashSeen = YES;
  [NSAnimationContext runAnimationGroup:^(NSAnimationContext *c) {
      c.duration = 3.0;
      [[self.splash animator] setAlphaValue:0];
    } completionHandler:^{
      if (!self.splashFading)
        return;                       /* 'sleep' brought it back during the fade */
      self.splash.hidden = YES;
      self.splashFading = NO;
      if ([self.termMode isEqualToString:@"detach"])
        {
        [self.entryPanel makeKeyAndOrderFront:nil];
        [self.entryPanel makeFirstResponder:self.input];
        }
      else
        [self.window makeFirstResponder:self.input];
    }];
  [self.window makeFirstResponder:self.input];
  }

@end
