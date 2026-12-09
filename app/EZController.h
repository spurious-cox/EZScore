#import <Cocoa/Cocoa.h>
#import "EZViews.h"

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

@interface EZController (Menus)
- (void)buildMenus;
- (void)addHelpTopicsToMenu:(NSMenu *)helpMenu;
- (void)helpTopics:(id)sender;
- (void)helpAll:(id)sender;
- (void)helpTopic:(NSMenuItem *)item;
@end

@interface EZController (Files)
- (void)openMeet:(id)sender;
- (void)saveMeet:(id)sender;
- (void)saveMeetAs:(id)sender;
- (void)copySavedFile:(NSString *)src to:(NSURL *)dest after:(NSDate *)start tries:(int)n;
- (void)importMeetFile:(id)sender;
- (void)askImportKind:(NSURL *)url;
- (void)importURL:(NSURL *)url asTemplate:(BOOL)tmpl confirmed:(BOOL)ok;
- (void)exportMenu:(NSButton *)b;
- (void)revealFile:(NSMenuItem *)item;
- (void)saveTemplate:(id)sender;
- (void)updateTemplate:(id)sender;
@end

@interface EZController (Window)
- (NSImageView *)markViewWithSize:(CGFloat)size;
- (NSParagraphStyle *)tabStyle;
- (NSFont *)mono;
- (void)copyAllOutput:(id)sender;
- (void)setTextSize:(CGFloat)size;
- (void)placeEntry:(NSString *)mode;
- (void)buildBar;
- (void)refocusInput;
- (void)quickCommand:(NSButton *)b;
- (void)fillCommand:(NSButton *)b;
- (void)clearOutput:(id)sender;
- (void)termTop:(id)sender;
- (void)termBottom:(id)sender;
- (void)termDetach:(id)sender;
- (BOOL)terminalCommand:(NSString *)line;
- (void)textBigger:(id)sender;
- (void)textSmaller:(id)sender;
- (void)textActual:(id)sender;
- (void)addTitleBarMarks;
- (void)showSplash;
- (void)goodbyeThenTerminate;
- (void)dismissSplash;
@end

@interface EZController (Engine)
- (NSString *)historyPath;
- (void)seedBundledFiles;
- (void)launchEngine;
- (void)appendOutput:(NSString *)s;
- (void)sendLine:(NSString *)line;
- (void)submitCommand:(NSString *)line;
- (BOOL)historyCommand:(NSString *)raw;
- (void)commandEntered:(id)sender;
- (void)setField:(NSTextView *)tv text:(NSString *)text;
- (BOOL)control:(NSControl *)control textView:(NSTextView *)tv doCommandBySelector:(SEL)sel;
- (void)stepHistory:(NSTextView *)tv by:(int)dir;
- (void)historyButton:(NSButton *)b;
- (void)sendButton:(id)sender;
@end
