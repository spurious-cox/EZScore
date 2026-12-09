#import <Cocoa/Cocoa.h>

@interface PromptCell : NSTextFieldCell
@end

@interface OutputView : NSTextView
@property (copy) void (^plainClick)(void);
@end

@interface SplashView : NSView
@property (strong) NSImage *art;
@property (assign) BOOL first;
@property (assign) BOOL goodbye;     /* after 'quit': the last line reads Goodbye */
@property (copy)   void (^onDismiss)(void);
@end
