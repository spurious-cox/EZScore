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

@implementation EZController (Engine)
- (NSString *)historyPath
{
  return [[NSHomeDirectory() stringByAppendingPathComponent:@".EZScoring"]
          stringByAppendingPathComponent:@".history"];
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

@end
