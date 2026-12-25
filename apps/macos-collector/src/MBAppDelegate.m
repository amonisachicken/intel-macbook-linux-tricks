#import "MBAppDelegate.h"
#import "MBCollector.h"
#import "MBUtilities.h"
#import <dispatch/dispatch.h>
#import <stdlib.h>
#import <string.h>

@interface MBAppDelegate ()
@property (nonatomic, strong) NSWindow *window;
@property (nonatomic, strong) NSButton *collectButton;
@property (nonatomic, strong) NSButton *revealButton;
@property (nonatomic, strong) NSProgressIndicator *progressBar;
@property (nonatomic, strong) NSTextField *statusLabel;
@property (nonatomic, strong) NSTextView *logView;
@property (nonatomic, strong) NSTextField *introLabel;
@property (nonatomic, assign) BOOL running;
@property (nonatomic, copy) NSString *lastOutputPath;
@property (nonatomic, copy) NSString *lastZipPath;
@end

@implementation MBAppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    (void)notification;
    [self buildMenu];
    [self buildWindow];
    [self.window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:YES];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender {
    (void)sender;
    return YES;
}

- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)sender {
    (void)sender;
    if (!self.running) return NSTerminateNow;
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"正在采集";
    alert.informativeText = @"采集和打包尚未完成，请等待结束后再退出。";
    [alert addButtonWithTitle:@"好"];
    [alert runModal];
    return NSTerminateCancel;
}

- (BOOL)windowShouldClose:(id)sender {
    (void)sender;
    if (!self.running) return YES;
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"正在采集";
    alert.informativeText = @"采集和打包尚未完成，请等待结束后再关闭窗口。";
    [alert addButtonWithTitle:@"好"];
    [alert runModal];
    return NO;
}

- (void)buildMenu {
    NSMenu *mainMenu = [[NSMenu alloc] init];

    NSMenuItem *appItem = [[NSMenuItem alloc] init];
    NSMenu *appMenu = [[NSMenu alloc] init];
    [appMenu addItemWithTitle:@"关于 Intel Mac 机型适配实用工具"
                       action:@selector(orderFrontStandardAboutPanel:)
                keyEquivalent:@""];
    [appMenu addItem:[NSMenuItem separatorItem]];
    [appMenu addItemWithTitle:@"隐藏 Intel Mac 机型适配实用工具"
                       action:@selector(hide:)
                keyEquivalent:@"h"];
    [appMenu addItemWithTitle:@"退出 Intel Mac 机型适配实用工具"
                       action:@selector(terminate:)
                keyEquivalent:@"q"];
    [appItem setSubmenu:appMenu];
    [mainMenu addItem:appItem];

    NSMenuItem *editItem = [[NSMenuItem alloc] init];
    NSMenu *editMenu = [[NSMenu alloc] initWithTitle:@"编辑"];
    [editMenu addItemWithTitle:@"拷贝" action:@selector(copy:) keyEquivalent:@"c"];
    [editMenu addItemWithTitle:@"全选" action:@selector(selectAll:) keyEquivalent:@"a"];
    [editItem setSubmenu:editMenu];
    [mainMenu addItem:editItem];

    NSMenuItem *windowItem = [[NSMenuItem alloc] init];
    NSMenu *windowMenu = [[NSMenu alloc] initWithTitle:@"窗口"];
    [windowMenu addItemWithTitle:@"最小化" action:@selector(performMiniaturize:) keyEquivalent:@"m"];
    [windowMenu addItemWithTitle:@"关闭" action:@selector(performClose:) keyEquivalent:@"w"];
    [windowItem setSubmenu:windowMenu];
    [mainMenu addItem:windowItem];

    [NSApp setMainMenu:mainMenu];
}

- (NSTextField *)labelWithFrame:(NSRect)frame text:(NSString *)text font:(NSFont *)font {
    NSTextField *label = [[NSTextField alloc] initWithFrame:frame];
    [label setEditable:NO];
    [label setSelectable:NO];
    [label setBordered:NO];
    [label setDrawsBackground:NO];
    [label setFont:font];
    [label setStringValue:text];
    [label setAutoresizingMask:NSViewWidthSizable];
    [[label cell] setWraps:YES];
    [[label cell] setLineBreakMode:NSLineBreakByWordWrapping];
    [label setAlignment:NSLeftTextAlignment];
    return label;
}

- (void)buildWindow {
    NSRect contentRect = NSMakeRect(0, 0, 620, 500);
    NSWindow *window = [[NSWindow alloc] initWithContentRect:contentRect
                                                   styleMask:(NSTitledWindowMask | NSClosableWindowMask |
                                                              NSMiniaturizableWindowMask)
                                                     backing:NSBackingStoreBuffered
                                                       defer:NO];
    window.title = @"Intel Mac 机型适配实用工具";
    window.delegate = self;
    [window setReleasedWhenClosed:NO];
    [window center];
    self.window = window;

    NSView *content = window.contentView;

    NSTextField *title = [self labelWithFrame:NSMakeRect(24, 448, 572, 30)
                                         text:@"Intel Mac 机型适配实用工具"
                                         font:[NSFont boldSystemFontOfSize:20]];
    [content addSubview:title];

    NSString *model = MBHardwareModelIdentifier() ?: @"未知机型";
    self.introLabel = [self labelWithFrame:NSMakeRect(24, 388, 572, 50)
                                       text:[NSString stringWithFormat:
                                             @"检测到 %@。本应用在这台 Mac 上本地运行，只读采集机型基本信息和 Linux 安装需要的固件，然后把目录和 zip 包放到桌面。",
                                             model]
                                       font:[NSFont systemFontOfSize:12]];
    [content addSubview:self.introLabel];

    self.collectButton = [[NSButton alloc] initWithFrame:NSMakeRect(24, 348, 220, 34)];
    [self.collectButton setButtonType:NSMomentaryPushInButton];
    [self.collectButton setBezelStyle:NSRoundedBezelStyle];
    [self.collectButton setTitle:@"开始采集并打包到桌面"];
    [self.collectButton setTarget:self];
    [self.collectButton setAction:@selector(collectPressed:)];
    [self.collectButton setFrame:NSMakeRect(24, 348, 220, 34)];
    [self.collectButton setKeyEquivalent:@"\r"];
    [content addSubview:self.collectButton];

    self.progressBar = [[NSProgressIndicator alloc] initWithFrame:NSMakeRect(264, 355, 312, 20)];
    [self.progressBar setStyle:NSProgressIndicatorBarStyle];
    [self.progressBar setIndeterminate:NO];
    [self.progressBar setMinValue:0.0];
    [self.progressBar setMaxValue:1.0];
    [self.progressBar setDoubleValue:0.0];
    [self.progressBar setAutoresizingMask:NSViewWidthSizable];
    [content addSubview:self.progressBar];

    self.statusLabel = [self labelWithFrame:NSMakeRect(24, 320, 572, 20)
                                       text:@"准备就绪"
                                       font:[NSFont systemFontOfSize:12]];
    [content addSubview:self.statusLabel];

    NSScrollView *scrollView = [[NSScrollView alloc] initWithFrame:NSMakeRect(24, 66, 572, 240)];
    [scrollView setBorderType:NSBezelBorder];
    [scrollView setHasVerticalScroller:YES];
    [scrollView setAutohidesScrollers:YES];
    [scrollView setAutoresizingMask:(NSViewWidthSizable | NSViewHeightSizable)];

    NSTextView *textView = [[NSTextView alloc] initWithFrame:NSMakeRect(0, 0, 550, 200)];
    [textView setEditable:NO];
    [textView setSelectable:YES];
    [textView setRichText:NO];
    [textView setFont:[NSFont fontWithName:@"Menlo" size:11] ?: [NSFont userFixedPitchFontOfSize:11]];
    [textView setTextColor:[NSColor textColor]];
    [textView setBackgroundColor:[NSColor textBackgroundColor]];
    [textView setTextContainerInset:NSMakeSize(7, 7)];
    [textView setHorizontallyResizable:NO];
    [textView setVerticallyResizable:YES];
    [textView setAutoresizingMask:NSViewWidthSizable];
    [[textView textContainer] setWidthTracksTextView:YES];
    [scrollView setDocumentView:textView];
    self.logView = textView;
    [content addSubview:scrollView];

    self.revealButton = [[NSButton alloc] initWithFrame:NSMakeRect(24, 22, 220, 32)];
    [self.revealButton setButtonType:NSMomentaryPushInButton];
    [self.revealButton setBezelStyle:NSRoundedBezelStyle];
    [self.revealButton setTitle:@"在 Finder 中显示输出"];
    [self.revealButton setTarget:self];
    [self.revealButton setAction:@selector(revealPressed:)];
    [self.revealButton setEnabled:NO];
    [self.revealButton setEnabled:NO];
    [content addSubview:self.revealButton];

    NSTextField *footer = [self labelWithFrame:NSMakeRect(264, 26, 332, 20)
                                          text:@"输出位置：桌面"
                                          font:[NSFont systemFontOfSize:11]];
    NSColor *footerColor = [NSColor darkGrayColor];
    if (@available(macOS 10.10, *)) footerColor = [NSColor labelColor];
    [footer setTextColor:footerColor];
    [content addSubview:footer];

    [self appendLog:@"准备就绪。点击“开始采集并打包到桌面”。"];

    const char *autostart = getenv("MB_COLLECTOR_AUTOSTART");
    if (autostart && strcmp(autostart, "1") == 0) {
        [self performSelector:@selector(collectPressed:) withObject:nil afterDelay:0.5];
    }
}

- (void)appendLog:(NSString *)message {
    if (!self.logView || !message.length) return;
    NSString *line = [message stringByAppendingString:@"\n"];
    NSDictionary *attributes = @{
        NSFontAttributeName: self.logView.font ?: [NSFont userFixedPitchFontOfSize:11],
        NSForegroundColorAttributeName: [NSColor textColor]
    };
    NSAttributedString *attributed = [[NSAttributedString alloc] initWithString:line attributes:attributes];
    [[self.logView textStorage] appendAttributedString:attributed];
    NSUInteger length = self.logView.textStorage.length;
    if (length) [self.logView scrollRangeToVisible:NSMakeRange(length - 1, 1)];
}

- (void)setStatus:(NSString *)text {
    self.statusLabel.stringValue = text ?: @"";
}

- (void)collectPressed:(id)sender {
    (void)sender;
    if (self.running) return;

    self.running = YES;
    [self.collectButton setEnabled:NO];
    [self.revealButton setEnabled:NO];
    [self.progressBar setDoubleValue:0.0];
    [self setStatus:@"开始采集…"];
    [self.logView setString:@""];

    const char *outputParent = getenv("MB_COLLECTOR_OUTPUT_PARENT");
    NSString *desktop = nil;
    if (outputParent && strlen(outputParent) > 0) {
        desktop = [NSString stringWithUTF8String:outputParent];
    } else {
        NSArray *desktopPaths = NSSearchPathForDirectoriesInDomains(NSDesktopDirectory, NSUserDomainMask, YES);
        desktop = desktopPaths.count ? desktopPaths.firstObject
                                     : [NSHomeDirectory() stringByAppendingPathComponent:@"Desktop"];
    }

    __weak MBAppDelegate *weakSelf = self;
    MBCollector *collector = [[MBCollector alloc] init];
    collector.progress = ^(NSString *message, double progress) {
        dispatch_async(dispatch_get_main_queue(), ^{
            MBAppDelegate *strongSelf = weakSelf;
            if (!strongSelf) return;
            [strongSelf setStatus:message ?: @"工作中…"];
            [strongSelf.progressBar setDoubleValue:MAX(0.0, MIN(1.0, progress))];
            [strongSelf appendLog:message ?: @""];
        });
    };

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *error = nil;
        NSString *output = [collector collectIntoParent:desktop exactPath:nil error:&error];
        NSArray *warnings = collector.warnings;
        NSString *archiveWarning = collector.archiveWarning;
        dispatch_async(dispatch_get_main_queue(), ^{
            MBAppDelegate *strongSelf = weakSelf;
            if (!strongSelf) return;
            strongSelf.running = NO;
            [strongSelf.collectButton setEnabled:YES];
            if (!output) {
                [strongSelf setStatus:@"采集失败"];
                NSString *message = error.localizedDescription ?: @"未知错误";
                [strongSelf appendLog:[NSString stringWithFormat:@"失败：%@", message]];
                NSAlert *alert = [[NSAlert alloc] init];
                alert.messageText = @"采集失败";
                alert.informativeText = message;
                [alert addButtonWithTitle:@"好"];
                [alert runModal];
                return;
            }

            strongSelf.lastOutputPath = output;
            strongSelf.lastZipPath = [output stringByAppendingString:@".zip"];
            [strongSelf.progressBar setDoubleValue:1.0];
            [strongSelf.revealButton setEnabled:YES];
            [strongSelf appendLog:[NSString stringWithFormat:@"输出目录：%@", output]];
            if ([[NSFileManager defaultManager] fileExistsAtPath:strongSelf.lastZipPath]) {
                [strongSelf appendLog:[NSString stringWithFormat:@"zip 包：%@", strongSelf.lastZipPath]];
            }
            if (archiveWarning.length) [strongSelf appendLog:[NSString stringWithFormat:@"警告：%@", archiveWarning]];
            for (NSString *warning in warnings) {
                [strongSelf appendLog:[NSString stringWithFormat:@"警告：%@", warning]];
            }
            if (warnings.count) {
                [strongSelf setStatus:[NSString stringWithFormat:@"完成，但有 %lu 条警告", (unsigned long)warnings.count]];
            } else {
                [strongSelf setStatus:@"完成：采集包已放到桌面"];
            }
        });
    });
}

- (void)revealPressed:(id)sender {
    (void)sender;
    if (self.lastOutputPath.length) {
        [[NSWorkspace sharedWorkspace] selectFile:self.lastOutputPath
                        inFileViewerRootedAtPath:@""];
    }
}

@end
