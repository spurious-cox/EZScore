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

@implementation EZController (Files)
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

@end
