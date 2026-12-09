#import "EZViews.h"

/* the command field's cell: the text, the placeholder and the cursor all start */
/* to the right of the mark, which sits inside the field's rectangle            */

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
