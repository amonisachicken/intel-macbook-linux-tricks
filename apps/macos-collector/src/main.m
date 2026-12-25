#import <Cocoa/Cocoa.h>
#import "MBAppDelegate.h"
#import "MBCollector.h"
#import "MBFirmware.h"
#import "MBT2Wifi.h"
#import "MBUtilities.h"

static void MBPrint(NSString *message) {
    if (message) fprintf(stdout, "%s\n", message.UTF8String);
}

static void MBPrintError(NSString *message) {
    if (message) fprintf(stderr, "%s\n", message.UTF8String);
}

static void MBPrintUsage(void) {
    MBPrint(@"Intel Mac 机型适配实用工具");
    MBPrint(@"");
    MBPrint(@"在待安装 Linux 的 Mac 上本地运行。无参数启动图形界面。");
    MBPrint(@"");
    MBPrint(@"用法（维护/自动化）：");
    MBPrint(@"  IntelMacAdapter --collect [--output <目录>]");
    MBPrint(@"      非交互采集；省略 --output 时自动在桌面生成包。");
    MBPrint(@"  IntelMacAdapter --version");
    MBPrint(@"  IntelMacAdapter --test-camera-direct <Mach-O> <输出固件>");
    MBPrint(@"  IntelMacAdapter --test-camera-current <输出固件>");
    MBPrint(@"  IntelMacAdapter --test-t2-plan <wifi目录> <RequestedFiles行文件>");
    MBPrint(@"");
    MBPrint(@"采集只读，不联网，不修改系统，不需要管理员密码。");
}

static NSString *MBDesktopPath(void) {
    NSArray *desktopPaths = NSSearchPathForDirectoriesInDomains(NSDesktopDirectory, NSUserDomainMask, YES);
    if (desktopPaths.count) return desktopPaths.firstObject;
    return [NSHomeDirectory() stringByAppendingPathComponent:@"Desktop"];
}

static int MBCollectCommand(NSArray *arguments) {
    NSString *output = nil;
    BOOL quiet = NO;
    for (NSUInteger i = 0; i < arguments.count; i++) {
        NSString *arg = arguments[i];
        if ([arg isEqualToString:@"--output"]) {
            if (++i >= arguments.count) {
                MBPrintError(@"--output 需要一个目录参数");
                return 2;
            }
            output = arguments[i];
        } else if ([arg isEqualToString:@"--quiet"]) {
            quiet = YES;
        } else {
            MBPrintError([NSString stringWithFormat:@"未知参数：%@", arg]);
            return 2;
        }
    }

    MBCollector *collector = [[MBCollector alloc] init];
    if (!quiet) {
        collector.progress = ^(NSString *message, double progress) {
            (void)progress;
            MBPrintError([NSString stringWithFormat:@"==> %@", message ?: @""]);
        };
    }
    NSError *error = nil;
    NSString *parent = output.length ? [output stringByDeletingLastPathComponent] : MBDesktopPath();
    NSString *exact = output.length ? output : nil;
    if (parent.length == 0) parent = @"/tmp";
    NSString *result = [collector collectIntoParent:parent exactPath:exact error:&error];
    if (!result) {
        MBPrintError([NSString stringWithFormat:@"采集失败：%@", error.localizedDescription ?: @"未知错误"]);
        return 1;
    }
    if (!quiet) {
        for (NSString *warning in collector.warnings) {
            MBPrintError([NSString stringWithFormat:@"警告：%@", warning]);
        }
    }
    MBPrint(result);
    NSString *zip = [result stringByAppendingString:@".zip"];
    if ([[NSFileManager defaultManager] fileExistsAtPath:zip]) MBPrint(zip);
    return 0;
}

static int MBTestCameraDirectCommand(NSArray *arguments) {
    if (arguments.count != 2) {
        MBPrintError(@"用法：--test-camera-direct <Mach-O> <输出固件>");
        return 2;
    }
    NSString *input = arguments[0];
    NSString *output = arguments[1];
    NSError *error = nil;
    NSData *data = MBExtractISPFromMachOData([NSData dataWithContentsOfFile:input options:0 error:&error], &error);
    if (!data) {
        MBPrintError([NSString stringWithFormat:@"提取失败：%@", error.localizedDescription ?: @"未知错误"]);
        return 1;
    }
    if (!MBWriteData(output, data, 0644, &error)) {
        MBPrintError([NSString stringWithFormat:@"写入失败：%@", error.localizedDescription ?: @"未知错误"]);
        return 1;
    }
    MBPrint([NSString stringWithFormat:@"%@  %lu bytes", MBSHA256Hex(data), (unsigned long)data.length]);
    return 0;
}

static int MBTestCameraCurrentCommand(NSArray *arguments) {
    if (arguments.count != 1) {
        MBPrintError(@"用法：--test-camera-current <输出固件>");
        return 2;
    }
    NSError *error = nil;
    NSString *source = nil;
    NSData *data = MBExtractISPFromCurrentSystem(&source, &error);
    if (!data) {
        MBPrintError([NSString stringWithFormat:@"提取失败：%@", error.localizedDescription ?: @"未知错误"]);
        return 1;
    }
    if (!MBWriteData(arguments[0], data, 0644, &error)) {
        MBPrintError([NSString stringWithFormat:@"写入失败：%@", error.localizedDescription ?: @"未知错误"]);
        return 1;
    }
    MBPrint([NSString stringWithFormat:@"%@  %lu bytes  %@", MBSHA256Hex(data), (unsigned long)data.length, source ?: @""]);
    return 0;
}

static int MBTestT2PlanCommand(NSArray *arguments) {
    if (arguments.count != 2) {
        MBPrintError(@"用法：--test-t2-plan <wifi目录> <RequestedFiles行文件>");
        return 2;
    }
    NSError *error = nil;
    NSString *text = MBReadTextFile(arguments[1], &error);
    if (!text.length) {
        MBPrintError([NSString stringWithFormat:@"读取 RequestedFiles 失败：%@", error.localizedDescription ?: @"空文件"]);
        return 1;
    }
    NSString *line = MBFindRequestedFilesLine(text) ?: text;
    NSDictionary *requested = MBParseRequestedFilesLine(line);
    NSArray *warnings = nil;
    NSArray *items = MBT2WifiPlan(arguments[0], requested, &warnings, &error);
    if (!items) {
        MBPrintError([NSString stringWithFormat:@"解析失败：%@", error.localizedDescription ?: @"未知错误"]);
        return 1;
    }
    for (MBT2WifiItem *item in items) {
        MBPrint([NSString stringWithFormat:@"%@\t%@\t%@\t%@\t%@", item.role, item.requestedRel, item.sourceRel, item.linuxName, item.sha256]);
    }
    for (NSString *warning in warnings) MBPrintError([NSString stringWithFormat:@"警告：%@", warning]);
    return 0;
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSMutableArray *arguments = [NSMutableArray array];
        for (int i = 1; i < argc; i++) {
            NSString *arg = [NSString stringWithUTF8String:argv[i]];
            [arguments addObject:arg ?: @""];
        }

        NSString *first = arguments.firstObject;
        if ([first isEqualToString:@"--help"] || [first isEqualToString:@"-h"]) {
            MBPrintUsage();
            return 0;
        }
        if ([first isEqualToString:@"--version"]) {
            MBPrint(MBCollectorVersion);
            return 0;
        }
        if ([first isEqualToString:@"--collect"]) {
            return MBCollectCommand([arguments subarrayWithRange:NSMakeRange(1, arguments.count - 1)]);
        }
        if ([first isEqualToString:@"--test-camera-direct"]) {
            return MBTestCameraDirectCommand([arguments subarrayWithRange:NSMakeRange(1, arguments.count - 1)]);
        }
        if ([first isEqualToString:@"--test-camera-current"]) {
            return MBTestCameraCurrentCommand([arguments subarrayWithRange:NSMakeRange(1, arguments.count - 1)]);
        }
        if ([first isEqualToString:@"--test-t2-plan"]) {
            return MBTestT2PlanCommand([arguments subarrayWithRange:NSMakeRange(1, arguments.count - 1)]);
        }
        if (first.length) {
            MBPrintError([NSString stringWithFormat:@"未知参数：%@", first]);
            MBPrintUsage();
            return 2;
        }

        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        MBAppDelegate *delegate = [[MBAppDelegate alloc] init];
        [NSApp setDelegate:delegate];
        [NSApp run];
        return 0;
    }
}
