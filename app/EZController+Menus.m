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

@implementation EZController (Menus)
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

@end
