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

@implementation EZController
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
