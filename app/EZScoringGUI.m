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

#import <Cocoa/Cocoa.h>

/* the command field's cell: the text, the placeholder and the cursor all start */
/* to the right of the mark, which sits inside the field's rectangle            */
@interface PromptCell : NSTextFieldCell
@end
@implementation PromptCell
- (NSRect)clearOfMark:(NSRect)r
  {
  r.origin.x += 30;
  r.size.width -= 30;
  return r;
  }
- (NSRect)drawingRectForBounds:(NSRect)r { return [self clearOfMark:[super drawingRectForBounds:r]]; }
- (NSRect)titleRectForBounds:(NSRect)r   { return [self clearOfMark:[super titleRectForBounds:r]]; }
@end

/* the results pane: a plain click (no drag, nothing selected) tells the controller, */
/* which moves the cursor to the detached command field                              */
@interface OutputView : NSTextView
@property (copy) void (^plainClick)(void);
@end

@implementation OutputView
- (void)mouseDown:(NSEvent *)event
  {
  [super mouseDown:event];                 /* runs until the button is released */
  if (self.selectedRange.length == 0 && self.plainClick)
    self.plainClick();
  }
@end

/* the startup splash and the "sleep" screen saver: the artwork with the app name,  */
/* version and a prompt.  Wide windows show the art filling the window under a dark */
/* gradient; tall windows show it whole with the text below.  A click or a key      */
/* press dismisses it (the controller fades it out).                                */
@interface SplashView : NSView
@property (strong) NSImage *art;
@property (assign) BOOL first;
@property (assign) BOOL goodbye;     /* after 'quit': the last line reads Goodbye */
@property (copy)   void (^onDismiss)(void);
@end

@implementation SplashView
- (BOOL)acceptsFirstResponder { return YES; }
- (BOOL)acceptsFirstMouse:(NSEvent *)e { return YES; }
- (void)mouseDown:(NSEvent *)e { if (self.onDismiss) self.onDismiss(); }
- (void)keyDown:(NSEvent *)e   { if (self.onDismiss) self.onDismiss(); }

/* one line of the title block: draws it centered with its top at y, returns its height */
- (CGFloat)line:(NSString *)t size:(CGFloat)sz weight:(NSFontWeight)w alpha:(CGFloat)a top:(CGFloat)y draw:(BOOL)draw
  {
  NSShadow *sh = [[NSShadow alloc] init];
  sh.shadowColor = [NSColor colorWithWhite:0 alpha:0.8];
  sh.shadowBlurRadius = 5;
  sh.shadowOffset = NSMakeSize(0, 0);
  NSDictionary *at = @{ NSFontAttributeName : [NSFont systemFontOfSize:sz weight:w],
                        NSForegroundColorAttributeName : [NSColor colorWithWhite:1 alpha:a],
                        NSShadowAttributeName : sh };
  NSSize ts = [t sizeWithAttributes:at];
  if (draw)
    [t drawAtPoint:NSMakePoint((self.bounds.size.width - ts.width) / 2, y - ts.height) withAttributes:at];
  return ts.height;
  }

/* the four-line title block, its top at y */
- (CGFloat)titlesTop:(CGFloat)y draw:(BOOL)draw
  {
  NSString *ver = [NSString stringWithFormat:@"Version %@",
      [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @""];
  NSString *go = self.goodbye ? @"Goodbye"
               : self.first ? @"Click the window or press a key to begin"
                            : @"Click the window or press a key to continue";
  CGFloat top = y;
  y -= [self line:@"EZScoring" size:48 weight:NSFontWeightBold alpha:1 top:y draw:draw] + 4;
  y -= [self line:@"Meet Competitions" size:24 weight:NSFontWeightMedium alpha:1 top:y draw:draw] + 6;
  y -= [self line:ver size:13 weight:NSFontWeightRegular alpha:0.8 top:y draw:draw] + 18;
  y -= [self line:go size:18 weight:NSFontWeightSemibold alpha:1 top:y draw:draw];
  return top - y;
  }

- (void)drawRect:(NSRect)dirty
  {
  NSRect b = self.bounds;
  [[NSColor blackColor] set];
  NSRectFill(b);
  NSSize s = self.art.size;
  BOOL art = self.art && s.width > 0 && s.height > 0;
  if (b.size.height > b.size.width)
    { /* tall: the whole image, with the text below it */
    CGFloat w = b.size.width, h = art ? w * s.height / s.width : 0;
    CGFloat tb = [self titlesTop:0 draw:NO];
    CGFloat block = h + 24 + tb;
    CGFloat y0 = (b.size.height - block) / 2 + tb + 24;        /* bottom of the image */
    if (art)
      [self.art drawInRect:NSMakeRect(0, y0, w, h) fromRect:NSZeroRect
                 operation:NSCompositingOperationSourceOver fraction:1];
    [self titlesTop:y0 - 24 draw:YES];
    }
  else
    { /* wide: the image fills the window; the text sits on a dark gradient */
    if (art)
      {
      CGFloat sc = MAX(b.size.width / s.width, b.size.height / s.height);
      NSSize d = NSMakeSize(s.width * sc, s.height * sc);
      [self.art drawInRect:NSMakeRect((b.size.width - d.width) / 2, (b.size.height - d.height) / 2, d.width, d.height)
                  fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1];
      }
    NSGradient *g = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithWhite:0 alpha:0.78]
                                                  endingColor:[NSColor colorWithWhite:0 alpha:0]];
    [g drawInRect:NSMakeRect(0, 0, b.size.width, b.size.height * 0.55) angle:90];
    CGFloat tb = [self titlesTop:0 draw:NO];
    [self titlesTop:28 + tb draw:YES];
    }
  }
@end

@interface EZController : NSObject <NSApplicationDelegate, NSWindowDelegate,
                                    NSTextFieldDelegate>
@property (strong) NSWindow      *window;
@property (strong) NSTextView    *output;
@property (strong) NSTextField   *input;
@property (strong) NSScrollView  *scrollView;
@property (assign) CGFloat        fontSize;
@property (strong) NSTask        *task;
@property (strong) NSPipe        *inPipe;
@property (strong) NSMutableArray<NSString *> *history;
@property (assign) NSInteger      historyPos;
@property (assign) BOOL           quitting;
@property (assign) BOOL           goodbyeStarted; /* the Goodbye splash is running */
@property (strong) NSString      *workDir;
@property (strong) NSPanel       *entryPanel;   /* the detached command field */
@property (copy)   NSString      *termMode;     /* top, bottom or detach      */
@property (copy)   NSString      *dockMode;     /* top or bottom: where it returns to */
@property (strong) SplashView    *splash;       /* the startup splash / sleep screen saver */
@property (assign) BOOL           splashSeen;   /* the startup splash has been dismissed once */
@property (assign) BOOL           splashFading; /* the splash is fading out */
@property (strong) NSView        *bar;          /* the button row under the command field */
@property (assign) CGFloat        barWidth;     /* width the buttons need */
@property (strong) NSView        *ctl;          /* history arrows and Send, right of the command field */
@end

@implementation EZController

- (NSString *)historyPath
{
  return [[NSHomeDirectory() stringByAppendingPathComponent:@".EZScoring"]
          stringByAppendingPathComponent:@".history"];
}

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

- (void)buildMenus
  {
  NSMenu *mainMenu = [[NSMenu alloc] init];

  /* application menu */
  NSMenuItem *appItem = [mainMenu addItemWithTitle:@"EZScoring" action:nil keyEquivalent:@""];
  NSMenu *appMenu = [[NSMenu alloc] initWithTitle:@"EZScoring"];
  [appMenu addItemWithTitle:@"About EZScoring"
                     action:@selector(orderFrontStandardAboutPanel:)
              keyEquivalent:@""];
  [appMenu addItem:[NSMenuItem separatorItem]];
  [appMenu addItemWithTitle:@"Hide EZScoring" action:@selector(hide:) keyEquivalent:@"h"];
  NSMenuItem *hideOthers = [appMenu addItemWithTitle:@"Hide Others"
                                              action:@selector(hideOtherApplications:)
                                       keyEquivalent:@"h"];
  hideOthers.keyEquivalentModifierMask = NSEventModifierFlagCommand | NSEventModifierFlagOption;
  [appMenu addItemWithTitle:@"Show All" action:@selector(unhideAllApplications:) keyEquivalent:@""];
  [appMenu addItem:[NSMenuItem separatorItem]];
  [appMenu addItemWithTitle:@"Quit EZScoring" action:@selector(terminate:) keyEquivalent:@"q"];
  appItem.submenu = appMenu;

  /* file menu */
  NSMenuItem *fileItem = [mainMenu addItemWithTitle:@"File" action:nil keyEquivalent:@""];
  NSMenu *fileMenu = [[NSMenu alloc] initWithTitle:@"File"];
  NSMenuItem *mi;
  mi = [fileMenu addItemWithTitle:@"Open Meet File…" action:@selector(openMeet:) keyEquivalent:@"o"];
  mi.target = self;
  [fileMenu addItem:[NSMenuItem separatorItem]];
  mi = [fileMenu addItemWithTitle:@"Save Meet Data" action:@selector(saveMeet:) keyEquivalent:@"s"];
  mi.target = self;
  mi = [fileMenu addItemWithTitle:@"Save Meet Data As…" action:@selector(saveMeetAs:) keyEquivalent:@"S"];
  mi.target = self;
  [fileMenu addItem:[NSMenuItem separatorItem]];
  mi = [fileMenu addItemWithTitle:@"Save as Template…" action:@selector(saveTemplate:) keyEquivalent:@""];
  mi.target = self;
  mi = [fileMenu addItemWithTitle:@"Update Template in Use" action:@selector(updateTemplate:) keyEquivalent:@""];
  mi.target = self;
  [fileMenu addItem:[NSMenuItem separatorItem]];
  [fileMenu addItemWithTitle:@"Close" action:@selector(performClose:) keyEquivalent:@"w"];
  fileItem.submenu = fileMenu;

  /* edit menu (standard responder chain actions) */
  NSMenuItem *editItem = [mainMenu addItemWithTitle:@"Edit" action:nil keyEquivalent:@""];
  NSMenu *editMenu = [[NSMenu alloc] initWithTitle:@"Edit"];
  [editMenu addItemWithTitle:@"Undo" action:@selector(undo:) keyEquivalent:@"z"];
  [editMenu addItemWithTitle:@"Redo" action:@selector(redo:) keyEquivalent:@"Z"];
  [editMenu addItem:[NSMenuItem separatorItem]];
  [editMenu addItemWithTitle:@"Cut" action:@selector(cut:) keyEquivalent:@"x"];
  [editMenu addItemWithTitle:@"Copy" action:@selector(copy:) keyEquivalent:@"c"];
  [editMenu addItemWithTitle:@"Paste" action:@selector(paste:) keyEquivalent:@"v"];
  [editMenu addItemWithTitle:@"Select All" action:@selector(selectAll:) keyEquivalent:@"a"];
  [editMenu addItem:[NSMenuItem separatorItem]];
  mi = [editMenu addItemWithTitle:@"Copy All Output" action:@selector(copyAllOutput:) keyEquivalent:@"c"];
  mi.keyEquivalentModifierMask = NSEventModifierFlagCommand | NSEventModifierFlagOption;
  mi.target = self;
  editItem.submenu = editMenu;

  /* view menu: text size */
  NSMenuItem *viewItem = [mainMenu addItemWithTitle:@"View" action:nil keyEquivalent:@""];
  NSMenu *viewMenu = [[NSMenu alloc] initWithTitle:@"View"];
  mi = [viewMenu addItemWithTitle:@"Bigger Text" action:@selector(textBigger:) keyEquivalent:@"+"];
  mi.target = self;
  mi = [viewMenu addItemWithTitle:@"Bigger Text" action:@selector(textBigger:) keyEquivalent:@"="];   /* \u2318= without Shift */
  mi.target = self;
  mi.hidden = YES;
  mi.allowsKeyEquivalentWhenHidden = YES;
  mi = [viewMenu addItemWithTitle:@"Smaller Text" action:@selector(textSmaller:) keyEquivalent:@"-"];
  mi.target = self;
  mi = [viewMenu addItemWithTitle:@"Actual Size" action:@selector(textActual:) keyEquivalent:@"0"];
  mi.target = self;
  [viewMenu addItem:[NSMenuItem separatorItem]];
  mi = [viewMenu addItemWithTitle:@"Command Field on Top" action:@selector(termTop:) keyEquivalent:@""];
  mi.target = self;
  mi = [viewMenu addItemWithTitle:@"Command Field on Bottom" action:@selector(termBottom:) keyEquivalent:@""];
  mi.target = self;
  mi = [viewMenu addItemWithTitle:@"Detach Command Field" action:@selector(termDetach:) keyEquivalent:@""];
  mi.target = self;
  viewItem.submenu = viewMenu;

  /* window menu */
  NSMenuItem *winItem = [mainMenu addItemWithTitle:@"Window" action:nil keyEquivalent:@""];
  NSMenu *winMenu = [[NSMenu alloc] initWithTitle:@"Window"];
  [winMenu addItemWithTitle:@"Minimize" action:@selector(performMiniaturize:) keyEquivalent:@"m"];
  [winMenu addItemWithTitle:@"Zoom" action:@selector(performZoom:) keyEquivalent:@""];
  [winMenu addItem:[NSMenuItem separatorItem]];
  [winMenu addItemWithTitle:@"Bring All to Front" action:@selector(arrangeInFront:) keyEquivalent:@""];
  winItem.submenu = winMenu;
  NSApp.windowsMenu = winMenu;

  /* help menu, built from the help file that ships in the bundle */
  NSMenuItem *helpItem = [mainMenu addItemWithTitle:@"Help" action:nil keyEquivalent:@""];
  NSMenu *helpMenu = [[NSMenu alloc] initWithTitle:@"Help"];
  mi = [helpMenu addItemWithTitle:@"EZScoring Help (all topics)"
                           action:@selector(helpTopics:) keyEquivalent:@"?"];
  mi.target = self;
  mi = [helpMenu addItemWithTitle:@"Every Command, In Detail"
                           action:@selector(helpAll:) keyEquivalent:@""];
  mi.target = self;
  [helpMenu addItem:[NSMenuItem separatorItem]];
  [self addHelpTopicsToMenu:helpMenu];
  helpItem.submenu = helpMenu;
  NSApp.helpMenu = helpMenu;

  [NSApp setMainMenu:mainMenu];
  }

/* parse ezscoring.hlp: 'TOPIC' lines are topics, '= name =' lines start  */
/* a section, which becomes a submenu of the Help menu                  */
- (void)addHelpTopicsToMenu:(NSMenu *)helpMenu
  {
  NSString *path = [[[NSBundle mainBundle] resourcePath]
                       stringByAppendingPathComponent:@"ezscoring.hlp"];
  NSString *text = [NSString stringWithContentsOfFile:path
                                             encoding:NSUTF8StringEncoding
                                                error:nil];
  if (!text)
    return;

  NSMenu *section = [[NSMenu alloc] initWithTitle:@"single character commands"];
  NSMenuItem *sectionItem = [helpMenu addItemWithTitle:@"single character commands"
                                                action:nil keyEquivalent:@""];
  sectionItem.submenu = section;

  for (NSString *line in [text componentsSeparatedByString:@"\n"])
    {
    if (![line hasPrefix:@"'"])
      continue;
    NSRange close = [line rangeOfString:@"'" options:0
                                  range:NSMakeRange(1, line.length - 1)];
    if (close.location == NSNotFound)
      continue;
    NSString *topic = [line substringWithRange:NSMakeRange(1, close.location - 1)];
    if ([topic hasPrefix:@"="])
      { /* a section header: start a new submenu */
      NSString *name = [[topic stringByReplacingOccurrencesOfString:@"=" withString:@""]
          stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
      section = [[NSMenu alloc] initWithTitle:name];
      sectionItem = [helpMenu addItemWithTitle:name action:nil keyEquivalent:@""];
      sectionItem.submenu = section;
      }
    else
      {
      NSMenuItem *item = [section addItemWithTitle:topic
                                            action:@selector(helpTopic:)
                                     keyEquivalent:@""];
      item.target = self;
      item.representedObject = topic.lowercaseString;
      }
    }
  }

/*****************************************************************************
/*  menu actions
/*****************************************************************************/

- (void)helpTopics:(id)sender   { [self submitCommand:@"help"]; }
- (void)helpAll:(id)sender      { [self submitCommand:@"help -all"]; }

- (void)helpTopic:(NSMenuItem *)item
  {
  /* 2.4-r14: credits is its own display; run it rather than describe it */
  if ([item.representedObject isEqualToString:@"credits"])
    [self submitCommand:@"credits"];
  else
    [self submitCommand:[NSString stringWithFormat:@"help %@", item.representedObject]];
  }

- (void)openMeet:(id)sender
  {
  NSOpenPanel *panel = [NSOpenPanel openPanel];
  panel.directoryURL = [NSURL fileURLWithPath:self.workDir];
  panel.canChooseDirectories = NO;
  panel.allowsMultipleSelection = NO;
  [panel beginSheetModalForWindow:self.window completionHandler:^(NSModalResponse r)
    {
    if (r == NSModalResponseOK && panel.URL)
      {
      NSString *path = panel.URL.path;
      /* sandboxed (App Store) build: the engine cannot read outside its container, so a */
      /* chosen file elsewhere is first copied into the meets folder                    */
      if (getenv("APP_SANDBOX_CONTAINER_ID") && ![path hasPrefix:self.workDir])
        {
        NSString *dst = [self.workDir stringByAppendingPathComponent:panel.URL.lastPathComponent];
        [[NSFileManager defaultManager] removeItemAtPath:dst error:nil];
        if ([[NSFileManager defaultManager] copyItemAtPath:path toPath:dst error:nil])
          path = dst;
        }
      [self submitCommand:[NSString stringWithFormat:@"< \"%@\"", path]];
      }
    }];
  }

- (void)saveMeet:(id)sender
  {
  [self submitCommand:@">"];
  }

- (void)saveMeetAs:(id)sender
  {
  NSSavePanel *panel = [NSSavePanel savePanel];
  panel.directoryURL = [NSURL fileURLWithPath:self.workDir];
  panel.nameFieldStringValue = @"meet.ez2";
  [panel beginSheetModalForWindow:self.window completionHandler:^(NSModalResponse r)
    {
    if (r == NSModalResponseOK && panel.URL)
      {
      if (!getenv("APP_SANDBOX_CONTAINER_ID") || [panel.URL.path hasPrefix:self.workDir])
        [self submitCommand:[NSString stringWithFormat:@"> \"%@\"", panel.URL.path]];
      else
        { /* sandboxed: the engine saves into its meets folder, then the file is copied to the chosen place */
        NSString *tmp = [self.workDir stringByAppendingPathComponent:panel.URL.lastPathComponent];
        NSURL *dest = panel.URL;
        NSDate *start = [NSDate date];
        [self submitCommand:[NSString stringWithFormat:@"> \"%@\"", tmp]];
        [self copySavedFile:tmp to:dest after:start tries:25];
        }
      }
    }];
  }

/* waits for the engine to finish writing src, then copies it to dest (sandbox Save As) */
- (void)copySavedFile:(NSString *)src to:(NSURL *)dest after:(NSDate *)start tries:(int)n
  {
  NSFileManager *fm = [NSFileManager defaultManager];
  NSDate *mod = [[fm attributesOfItemAtPath:src error:nil] fileModificationDate];
  if (mod && [mod timeIntervalSinceDate:start] >= -1.0)
    {
    [fm removeItemAtURL:dest error:nil];
    if (![fm copyItemAtURL:[NSURL fileURLWithPath:src] toURL:dest error:nil])
      [self appendOutput:[NSString stringWithFormat:@"Could not copy the meet to %@.\n", dest.path]];
    return;
    }
  if (n > 0)
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{ [self copySavedFile:src to:dest after:start tries:n - 1]; });
  }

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

/* Import...: copy a chosen file into the meets folder or the templates folder */
- (void)importMeetFile:(id)sender
  {
  NSOpenPanel *panel = [NSOpenPanel openPanel];
  panel.canChooseDirectories = NO;
  panel.allowsMultipleSelection = NO;
  panel.message = @"Choose a meet or template file (.ez2 or .ez) to import";
  [panel beginSheetModalForWindow:self.window completionHandler:^(NSModalResponse r)
    {
    if (r == NSModalResponseOK && panel.URL)
      {
      NSURL *url = panel.URL;
      dispatch_async(dispatch_get_main_queue(), ^{ [self askImportKind:url]; });
      }
    }];
  }

- (void)askImportKind:(NSURL *)url
  {
  NSAlert *a = [[NSAlert alloc] init];
  a.messageText = [NSString stringWithFormat:@"Import %@", url.lastPathComponent];
  a.informativeText = @"Is this file a meet or a template?";
  [a addButtonWithTitle:@"Meet"];
  [a addButtonWithTitle:@"Template"];
  [a addButtonWithTitle:@"Cancel"];
  [a beginSheetModalForWindow:self.window completionHandler:^(NSModalResponse r)
    {
    if (r == NSAlertFirstButtonReturn || r == NSAlertSecondButtonReturn)
      [self importURL:url asTemplate:(r == NSAlertSecondButtonReturn) confirmed:NO];
    [self refocusInput];
    }];
  }

- (void)importURL:(NSURL *)url asTemplate:(BOOL)tmpl confirmed:(BOOL)ok
  {
  NSFileManager *fm = [NSFileManager defaultManager];
  NSString *dir = tmpl ? [self.workDir stringByAppendingPathComponent:@"templates"] : self.workDir;
  NSString *dst = [dir stringByAppendingPathComponent:url.lastPathComponent];
  NSString *base = url.lastPathComponent.stringByDeletingPathExtension;

  [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
  if ([fm fileExistsAtPath:dst] && !ok)
    {
    if ([url.path isEqualToString:dst])
      {
      [self appendOutput:[NSString stringWithFormat:@"%@ is already there.\n", url.lastPathComponent]];
      return;
      }
    NSAlert *a = [[NSAlert alloc] init];
    a.messageText = [NSString stringWithFormat:@"Replace %@?", url.lastPathComponent];
    a.informativeText = @"A file with that name is already there; replacing it cannot be undone.";
    [a addButtonWithTitle:@"Replace"];
    [a addButtonWithTitle:@"Cancel"];
    [a beginSheetModalForWindow:self.window completionHandler:^(NSModalResponse r)
      {
      if (r == NSAlertFirstButtonReturn)
        [self importURL:url asTemplate:tmpl confirmed:YES];
      }];
    return;
    }
  [fm removeItemAtPath:dst error:nil];
  NSError *err = nil;
  if ([fm copyItemAtPath:url.path toPath:dst error:&err])
    [self appendOutput:tmpl
        ? [NSString stringWithFormat:@"Imported template %@. TEMplate %@ starts a new meet from it.\n",
                                     url.lastPathComponent, base]
        : [NSString stringWithFormat:@"Imported %@. REAd %@ loads it.\n", url.lastPathComponent, base]];
  else
    [self appendOutput:[NSString stringWithFormat:@"Import failed: %@\n", err.localizedDescription]];
  }

/* Export: a menu of the meets and templates; the chosen file is shown in Finder */
- (void)exportMenu:(NSButton *)b
  {
  NSMenu *m = [[NSMenu alloc] initWithTitle:@"Export"];
  NSFileManager *fm = [NSFileManager defaultManager];
  NSString *tdir = [self.workDir stringByAppendingPathComponent:@"templates"];
  NSUInteger count = 0;

  for (int pass = 0; pass < 2; pass++)
    {
    NSString *dir = pass ? tdir : self.workDir;
    NSMutableArray *names = [NSMutableArray array];
    for (NSString *n in [fm contentsOfDirectoryAtPath:dir error:nil])
      if ([@[@"ez", @"ez2"] containsObject:n.pathExtension])
        [names addObject:n];
    [names sortUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
    if (!names.count)
      continue;
    NSMenuItem *hd = [m addItemWithTitle:(pass ? @"Templates" : @"Meets") action:nil keyEquivalent:@""];
    hd.enabled = NO;
    for (NSString *n in names)
      {
      NSMenuItem *mi = [m addItemWithTitle:n action:@selector(revealFile:) keyEquivalent:@""];
      mi.target = self;
      mi.indentationLevel = 1;
      mi.representedObject = [dir stringByAppendingPathComponent:n];
      count++;
      }
    }
  if (!count)
    [m addItemWithTitle:@"No meets or templates" action:nil keyEquivalent:@""].enabled = NO;
  [m popUpMenuPositioningItem:nil atLocation:NSMakePoint(0, 0) inView:b];
  [self refocusInput];
  }

- (void)revealFile:(NSMenuItem *)item
  {
  [[NSWorkspace sharedWorkspace] activateFileViewerSelectingURLs:
      @[ [NSURL fileURLWithPath:item.representedObject] ]];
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

/* File > Save as Template: asks for a name, then TEMplate -save <name>      */
/* (the setup only: no competitors or scores; the engine confirms before    */
/* it replaces an existing template)                                         */
- (void)saveTemplate:(id)sender
  {
  NSAlert *alert = [[NSAlert alloc] init];
  alert.messageText = @"Save as Template";
  alert.informativeText = @"Saves this meet's setup (events, divisions, teams, title, scoring, high score, competitor format and aliases, but no competitors or scores) as a template you can start new meets from.";
  [alert addButtonWithTitle:@"Save"];
  [alert addButtonWithTitle:@"Cancel"];
  NSTextField *name = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 260, 24)];
  name.placeholderString = @"template name";
  alert.accessoryView = name;
  alert.window.initialFirstResponder = name;
  [alert beginSheetModalForWindow:self.window completionHandler:^(NSModalResponse r)
    {
    NSString *t = [name.stringValue stringByTrimmingCharactersInSet:
                   [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    t = [t stringByReplacingOccurrencesOfString:@"\"" withString:@""];
    if (r == NSAlertFirstButtonReturn && t.length)
      [self submitCommand:[NSString stringWithFormat:@"TEMplate -save \"%@\"", t]];
    }];
  }

- (void)updateTemplate:(id)sender
  {
  [self submitCommand:@"TEMplate -save"];
  }

/*****************************************************************************
/*  application lifecycle and window
/*****************************************************************************/

- (void)applicationWillFinishLaunching:(NSNotification *)note
  {
  [NSWindow setAllowsAutomaticWindowTabbing:NO];    /* one window; no tab items in the View menu */
  [self buildMenus];
  }

- (void)applicationDidFinishLaunching:(NSNotification *)note
  {
  self.history = [NSMutableArray array];
  { /* the last 100 commands persist between launches (~/.EZScoring/.history) */
  NSString *saved = [NSString stringWithContentsOfFile:[self historyPath]
                                              encoding:NSUTF8StringEncoding error:nil];
  for (NSString *l in [saved componentsSeparatedByString:@"\n"])
    if (l.length)
      [self.history addObject:l];
  while (self.history.count > 100)
    [self.history removeObjectAtIndex:0];
  }
  self.historyPos = (NSInteger) self.history.count;
  self.quitting = NO;
  self.workDir = [NSHomeDirectory() stringByAppendingPathComponent:@".EZScoring"];
  [[NSFileManager defaultManager] createDirectoryAtPath:self.workDir
                            withIntermediateDirectories:YES
                                             attributes:nil
                                                  error:nil];

  NSRect frame = NSMakeRect(0, 0, 900, 620);
  NSUInteger style = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                     NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable;
  self.window = [[NSWindow alloc] initWithContentRect:frame
                                            styleMask:style
                                              backing:NSBackingStoreBuffered
                                                defer:NO];
  self.window.title = @"EZScoring";
  /* the app name is the window title, at the beginning of the title bar */
  self.window.delegate = self;

  NSView *content = self.window.contentView;

  /* command field along the top */
  /* the command field; the mark sits inside its rectangle, at the left */
  [NSTextField setCellClass:[PromptCell class]];
  self.input = [[NSTextField alloc] initWithFrame:NSMakeRect(8, frame.size.height - 34, frame.size.width - 16, 26)];
  [NSTextField setCellClass:[NSTextFieldCell class]];
  NSImageView *prompt = [self markViewWithSize:20];
  prompt.frame = NSMakeRect(6, 3, 20, 20);
  [self.input addSubview:prompt];
  self.input.font = [self mono];
  self.input.delegate = self;
  self.input.target = self;
  self.input.action = @selector(commandEntered:);
  self.input.placeholderString = @"type a command - 'help' lists them all";
  self.input.autoresizingMask = NSViewWidthSizable | NSViewMinYMargin;
  [content addSubview:self.input];

  /* scrolling output view below it */
  NSScrollView *scroll = [[NSScrollView alloc]
      initWithFrame:NSMakeRect(0, 0, frame.size.width, frame.size.height - 42)];
  scroll.hasVerticalScroller = YES;
  scroll.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;

  OutputView *ov = [[OutputView alloc] initWithFrame:scroll.bounds];
  __weak EZController *weakSelf = self;
  ov.plainClick = ^{
    EZController *me = weakSelf;
    if (me && [me.termMode isEqualToString:@"detach"])
      { /* detached: a click in the results goes on to the floating command field */
      [me.entryPanel makeKeyAndOrderFront:nil];
      [me.entryPanel makeFirstResponder:me.input];
      }
  };
  self.output = ov;
  self.output.editable = NO;
  self.output.selectable = YES;                 /* drag to select, then Command-C */
  self.output.richText = NO;
  self.output.font = [self mono];
  self.output.autoresizingMask = NSViewWidthSizable;
  self.output.textContainer.widthTracksTextView = YES;
  scroll.documentView = self.output;
  self.scrollView = scroll;
  [content addSubview:scroll];
  [self buildBar];

  /* the window's position and size are remembered between launches */
  if (![self.window setFrameUsingName:@"EZScoringMain"])
    [self.window center];
  [self.window setFrameAutosaveName:@"EZScoringMain"];

  [self.window makeKeyAndOrderFront:nil];
  { /* where the command field was last time; read before anything re-places it */
  NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
  NSString *savedTerm = [ud stringForKey:@"termMode"] ?: @"top";
  self.dockMode = [[ud stringForKey:@"dockMode"] isEqualToString:@"bottom"] ? @"bottom" : @"top";
  self.termMode = savedTerm;
  if ([self mono] && self.fontSize != 13.0)
    [self setTextSize:self.fontSize];             /* the size used last time */
  [self placeEntry:savedTerm];
  }
  [self addTitleBarMarks];
  [self.window makeFirstResponder:self.input];
  [self showSplash];                                /* startup splash: waits for a click or key */
  [NSApp activateIgnoringOtherApps:YES];

  [self launchEngine];
  }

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

/* copies the bundled templates and examples into the meets folder; a file already there is kept */
- (void)seedBundledFiles
  {
  NSFileManager *fm = [NSFileManager defaultManager];
  NSString *seed = [[[NSBundle mainBundle] resourcePath] stringByAppendingPathComponent:@"Seed"];
  for (NSString *sub in @[@"templates", @"examples"])
    {
    NSString *from = [seed stringByAppendingPathComponent:sub];
    NSString *to = [self.workDir stringByAppendingPathComponent:sub];
    [fm createDirectoryAtPath:to withIntermediateDirectories:YES attributes:nil error:nil];
    for (NSString *n in [fm contentsOfDirectoryAtPath:from error:nil])
      {
      NSString *dst = [to stringByAppendingPathComponent:n];
      if (![fm fileExistsAtPath:dst])
        [fm copyItemAtPath:[from stringByAppendingPathComponent:n] toPath:dst error:nil];
      }
    }
  }

- (void)launchEngine
  {
  [self seedBundledFiles];
  NSString *resources = [[NSBundle mainBundle] resourcePath];
  NSString *engine = [resources stringByAppendingPathComponent:@"ezscoring"];

  self.task = [[NSTask alloc] init];
  self.task.executableURL = [NSURL fileURLWithPath:engine];
  self.task.currentDirectoryURL = [NSURL fileURLWithPath:self.workDir];

  self.inPipe = [NSPipe pipe];
  NSPipe *outPipe = [NSPipe pipe];
  self.task.standardInput  = self.inPipe;
  self.task.standardOutput = outPipe;
  self.task.standardError  = outPipe;

  __weak EZController *weakSelf = self;
  outPipe.fileHandleForReading.readabilityHandler = ^(NSFileHandle *h)
    {
    NSData *d = h.availableData;
    if (d.length)
      {
      NSString *s = [[NSString alloc] initWithData:d encoding:NSUTF8StringEncoding];
      if (s)
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf appendOutput:s]; });
      }
    };

  self.task.terminationHandler = ^(NSTask *t)
    {
    dispatch_async(dispatch_get_main_queue(), ^
      {
      EZController *me = weakSelf;
      if (!me) return;
      if (me.quitting)
        [me goodbyeThenTerminate];
      else
        {
        [me appendOutput:@"\n[EZScoring engine exited - close the window to quit]\n"];
        me.input.enabled = NO;
        }
      });
    };

  NSError *err = nil;
  if (![self.task launchAndReturnError:&err])
    [self appendOutput:[NSString stringWithFormat:@"Could not start the EZScoring engine: %@\n",
                        err.localizedDescription]];
  else
    [self appendOutput:[NSString stringWithFormat:@"[meet files live in %@]\n", self.workDir]];
  }

- (void)appendOutput:(NSString *)s
  {
  /* the engine offers a corrected command as a line "\001EDIT <text>": it goes   */
  /* into the command field for resubmitting and is not shown in the output     */
  NSRange er = [s rangeOfString:@"\001EDIT "];
  if (er.location != NSNotFound)
    {
    NSRange nl = [s rangeOfString:@"\n" options:0
                            range:NSMakeRange(er.location, s.length - er.location)];
    NSUInteger textEnd = (nl.location == NSNotFound) ? s.length : nl.location;
    NSUInteger lineEnd = (nl.location == NSNotFound) ? s.length : nl.location + 1;
    NSString *fix = [s substringWithRange:NSMakeRange(er.location + 6, textEnd - (er.location + 6))];
    s = [s stringByReplacingCharactersInRange:NSMakeRange(er.location, lineEnd - er.location)
                                   withString:@""];
    self.input.stringValue = fix;
    [self.window makeFirstResponder:self.input];
    NSText *ed = [self.input currentEditor];
    ed.selectedRange = NSMakeRange(fix.length, 0);
    }
  NSAttributedString *a = [[NSAttributedString alloc]
      initWithString:s attributes:@{ NSFontAttributeName : [self mono],
                                    NSParagraphStyleAttributeName : [self tabStyle] }];
  [self.output.textStorage appendAttributedString:a];
  [self.output scrollRangeToVisible:NSMakeRange(self.output.string.length, 0)];
  }

- (void)sendLine:(NSString *)line
  {
  if (self.task.running)
    {
    NSString *full = [line stringByAppendingString:@"\n"];
    [self.inPipe.fileHandleForWriting writeData:
        [full dataUsingEncoding:NSUTF8StringEncoding]];
    }
  }

/* echo a command into the output pane and hand it to the engine */
- (void)submitCommand:(NSString *)line
  {
  [self appendOutput:[line stringByAppendingString:@"\n"]];
  if ([self terminalCommand:line])
    return;
  if ([[line stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceCharacterSet]].lowercaseString hasPrefix:@"quit"])
    self.quitting = YES;
  [self sendLine:line];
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

/* HIStory [n | text] lists the remembered commands, the newest (number 1) last, each   */
/* with its number; % <n> puts that numbered command in the command field.  Both are handled here because the       */
/* history lives in this window; neither is remembered or sent to the engine.           */
- (BOOL)historyCommand:(NSString *)raw
  {
  NSCharacterSet *ws = [NSCharacterSet whitespaceCharacterSet];
  NSString       *t = [raw stringByTrimmingCharactersInSet:ws];
  NSInteger       count = (NSInteger) self.history.count;

  if ([t hasPrefix:@"%"])
    {
    NSString *arg = [[t substringFromIndex:1] stringByTrimmingCharactersInSet:ws];
    BOOL      digits = arg.length &&
        [arg rangeOfCharacterFromSet:[[NSCharacterSet decimalDigitCharacterSet] invertedSet]].location == NSNotFound;
    NSInteger n = digits ? arg.integerValue : 0;

    if (n >= 1 && n <= count)
      {
      self.input.stringValue = self.history[(NSUInteger) (count - n)];     /* 1 is the newest */
      self.historyPos = count;
      [self refocusInput];
      NSText *ed = [self.input currentEditor];
      ed.selectedRange = NSMakeRange(ed.string.length, 0);
      }
    else
      [self appendOutput:[NSString stringWithFormat:@"%@\nNo history entry '%@'. HIStory lists them.\n", t, arg]];
    return (YES);
    }
  NSRange   sp = [t rangeOfCharacterFromSet:ws];
  NSString *w = ((sp.location == NSNotFound) ? t : [t substringToIndex:sp.location]).lowercaseString;
  if (w.length < 3 || ![@"history" hasPrefix:w])
    return (NO);
  NSString *rest = (sp.location == NSNotFound) ? @"" :
      [[t substringFromIndex:sp.location] stringByTrimmingCharactersInSet:ws];
  BOOL      digits = rest.length &&
      [rest rangeOfCharacterFromSet:[[NSCharacterSet decimalDigitCharacterSet] invertedSet]].location == NSNotFound;
  NSInteger last = 0, listed = 0;                 /* the newest command is number 1 */
  NSMutableString *out = [NSMutableString stringWithFormat:@"%@\n", t];

  if (digits)
    last = MAX(0, count - rest.integerValue);
  for (NSInteger j = last; j < count; j++)      /* oldest first, so 1 ends up at the bottom */
    {
    NSString *h = self.history[(NSUInteger) j];
    if (rest.length && !digits && [h rangeOfString:rest options:NSCaseInsensitiveSearch].location == NSNotFound)
      continue;
    [out appendFormat:@"%4ld  %@\n", (long) (count - j), h];
    listed++;
    }
  if (!listed)
    [out appendString:rest.length && !digits
         ? [NSString stringWithFormat:@"No history entries match '%@'.\n", rest]
         : @"History is empty.\n"];
  [self appendOutput:out];
  return (YES);
  } /* historyCommand */

- (void)commandEntered:(id)sender
  {
  NSString *line = self.input.stringValue;
  self.input.stringValue = @"";
  if ([[line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]]
       .lowercaseString isEqualToString:@"sleep"])
    { /* unpublished: show the screen saver; not remembered, not sent to the engine */
    [self showSplash];
    return;
    }
  if ([self historyCommand:line])           /* HIStory and %: about the history itself */
    return;
  if (line.length)
    { /* the last 100 commands are remembered */
    [self.history addObject:line];
    if (self.history.count > 100)
      [self.history removeObjectAtIndex:0];
    [[self.history componentsJoinedByString:@"\n"] writeToFile:[self historyPath]
        atomically:YES encoding:NSUTF8StringEncoding error:nil];
    }
  self.historyPos = (NSInteger) self.history.count;
  [self submitCommand:line];
  }

/* put recalled text in the command field with the cursor at its end and */
/* nothing selected                                                       */
- (void)setField:(NSTextView *)tv text:(NSString *)text
  {
  tv.string = text;
  [tv setSelectedRange:NSMakeRange(text.length, 0)];
  }

/* up/down arrow history in the command field */
- (BOOL)control:(NSControl *)control
       textView:(NSTextView *)tv
    doCommandBySelector:(SEL)sel
  {
  if (sel == @selector(moveUp:))
    {
    [self stepHistory:tv by:-1];
    return YES;
    }
  if (sel == @selector(moveDown:))
    {
    [self stepHistory:tv by:1];
    return YES;
    }
  return NO;
  }

/* one step back (-1) or forward (+1) through the remembered commands */
- (void)stepHistory:(NSTextView *)tv by:(int)dir
  {
  if (dir < 0)
    {
    if (self.historyPos > 0)
      {
      self.historyPos--;
      [self setField:tv text:self.history[(NSUInteger) self.historyPos]];
      }
    }
  else if (self.historyPos < (NSInteger) self.history.count - 1)
    {
    self.historyPos++;
    [self setField:tv text:self.history[(NSUInteger) self.historyPos]];
    }
  else
    {
    self.historyPos = (NSInteger) self.history.count;
    [self setField:tv text:@""];
    }
  }

/* the up and down arrow buttons: the same as the arrow keys in the field */
- (void)historyButton:(NSButton *)b
  {
  [self refocusInput];
  NSTextView *tv = (NSTextView *) [self.input currentEditor];
  if (tv)
    [self stepHistory:tv by:(int) b.tag];
  }

/* the Send button: the same as pressing Return in the field */
- (void)sendButton:(id)sender
  {
  [self commandEntered:nil];
  [self refocusInput];
  }

/* closing the window or Cmd-Q sends 'quit' to the engine first so the */
/* save-your-changes question can be answered in the window            */
- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)app
  {
  if (self.task.running && !self.quitting)
    {
    self.quitting = YES;
    [self submitCommand:@"quit"];
    return NSTerminateCancel;   /* engine exit completes the quit */
    }
  return NSTerminateNow;
  }

- (BOOL)windowShouldClose:(NSWindow *)w
  {
  if (w == self.entryPanel)
    { /* closing the floating field puts it back in the main window */
    [self placeEntry:self.dockMode];
    return NO;
    }
  [NSApp terminate:nil];
  return NO;
  }

- (void)applicationWillTerminate:(NSNotification *)note
  {
  if (self.task.running)
    [self.task terminate];
  }

@end

int main(int argc, const char *argv[])
  {
  @autoreleasepool
    {
    { /* 2.4-r39: the data folder moves from ~/.EZScore to ~/.EZScoring once */
      NSFileManager *fm = [NSFileManager defaultManager];
      NSString *oldD = [NSHomeDirectory() stringByAppendingPathComponent:@".EZScore"];
      NSString *newD = [NSHomeDirectory() stringByAppendingPathComponent:@".EZScoring"];
      if (![fm fileExistsAtPath:newD] && [fm fileExistsAtPath:oldD])
        [fm moveItemAtPath:oldD toPath:newD error:nil];
    }
    NSApplication *app = [NSApplication sharedApplication];
    [app setActivationPolicy:NSApplicationActivationPolicyRegular];
    EZController *c = [[EZController alloc] init];
    app.delegate = c;
    [app run];
    }
  return 0;
  }
