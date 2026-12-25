#import "MBCollector.h"
#import "MBFirmware.h"
#import "MBT2Wifi.h"
#import "MBUtilities.h"
#import <sys/sysctl.h>
#import <sys/stat.h>
#import <unistd.h>
#import <stdlib.h>
#import <string.h>
#import <dispatch/dispatch.h>

static NSString * const MBErrorDomain = @"MacBookCollector";
static NSString * const MBKnownCameraFirmwareSHA256 =
    @"240ef2e991f1d089d8228ce11d92b66bfa4b3d7289ec4fee228b64a713024330";

static NSError *MBCollectorError(NSString *message) {
    return [NSError errorWithDomain:MBErrorDomain
                                code:1
                            userInfo:@{NSLocalizedDescriptionKey: message ?: @"采集失败"}];
}

static NSString *MBSysctlString(const char *name) {
    size_t length = 0;
    if (sysctlbyname(name, NULL, &length, NULL, 0) != 0 || length == 0) return nil;
    char *buffer = malloc(length + 1);
    if (!buffer) return nil;
    if (sysctlbyname(name, buffer, &length, NULL, 0) != 0) {
        free(buffer);
        return nil;
    }
    buffer[length] = '\0';
    NSString *value = [NSString stringWithUTF8String:buffer];
    free(buffer);
    return MBTrim(value);
}

static NSNumber *MBSysctlUInt64(const char *name) {
    uint64_t value = 0;
    size_t length = sizeof(value);
    if (sysctlbyname(name, &value, &length, NULL, 0) != 0) return nil;
    return @(value);
}

static id MBOrNull(id value) {
    return value ?: [NSNull null];
}

static NSString *MBValueOrUnknown(id value) {
    if (!value || value == [NSNull null]) return @"未知";
    if ([value isKindOfClass:[NSArray class]]) {
        NSArray *array = value;
        return array.count ? [array componentsJoinedByString:@"；"] : @"未检测到";
    }
    return [NSString stringWithFormat:@"%@", value];
}

static NSString *MBHumanStatus(id status) {
    NSString *value = status && status != [NSNull null] ? [NSString stringWithFormat:@"%@", status] : @"";
    if ([value isEqualToString:@"collected"]) return @"已采集";
    if ([value isEqualToString:@"collected-unverified"]) return @"已采集（未验证）";
    if ([value isEqualToString:@"incomplete"]) return @"部分采集";
    if ([value isEqualToString:@"unavailable"]) return @"不可用";
    if ([value isEqualToString:@"not_required"]) return @"不需要";
    if ([value isEqualToString:@"not_applicable"]) return @"不适用";
    if ([value isEqualToString:@"needs-manual-firmware"]) return @"需手工补充";
    if ([value isEqualToString:@"not_present"]) return @"未检测到";
    if ([value isEqualToString:@"unknown"]) return @"未知";
    if ([value isEqualToString:@"error"]) return @"失败";
    if ([value isEqualToString:@"unverified"]) return @"未验证";
    return value.length ? value : @"未知";
}

static NSString *MBMarkdownCell(NSString *value) {
    NSString *text = MBValueOrUnknown(value);
    text = [text stringByReplacingOccurrencesOfString:@"|" withString:@"\\|"];
    text = [text stringByReplacingOccurrencesOfString:@"\n" withString:@" "];
    return text;
}


static NSArray *MBUniqueValues(NSArray *values) {
    NSMutableArray *unique = [NSMutableArray array];
    for (id value in values) {
        if (!value || value == [NSNull null]) continue;
        NSString *text = [NSString stringWithFormat:@"%@", value];
        if (!text.length) continue;
        if (![unique containsObject:text]) [unique addObject:text];
    }
    return unique;
}

static BOOL MBModelIsT1(NSString *model) {
    static NSSet *models = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        models = [NSSet setWithArray:@[
            @"MacBookPro13,2", @"MacBookPro13,3",
            @"MacBookPro14,2", @"MacBookPro14,3"
        ]];
    });
    return [models containsObject:model];
}

static BOOL MBModelIsT2(NSString *model) {
    if (!model.length) return NO;
    if ([model hasPrefix:@"MacBookPro15,"] || [model hasPrefix:@"MacBookPro16,"] ||
        [model hasPrefix:@"MacBookAir8,"] || [model hasPrefix:@"MacBookAir9,"] ||
        [model isEqualToString:@"Macmini8,1"] || [model isEqualToString:@"MacPro7,1"] ||
        [model isEqualToString:@"Macmini9,1"] || [model isEqualToString:@"iMacPro1,1"]) {
        return YES;
    }
    return NO;
}

static NSString *MBIoregLineWithoutPrefix(NSString *line) {
    NSUInteger i = 0;
    while (i < line.length) {
        unichar c = [line characterAtIndex:i];
        if (c == ' ' || c == '|') i++;
        else break;
    }
    return [line substringFromIndex:i];
}

static NSString *MBQuotedProperty(NSString *properties, NSString *name) {
    NSString *marker = [NSString stringWithFormat:@"\"%@\" = \"", name];
    NSRange start = [properties rangeOfString:marker];
    if (start.location == NSNotFound) return nil;
    NSUInteger valueStart = start.location + start.length;
    NSRange end = [properties rangeOfString:@"\"" options:0 range:NSMakeRange(valueStart, properties.length - valueStart)];
    if (end.location == NSNotFound) return nil;
    return [properties substringWithRange:NSMakeRange(valueStart, end.location - valueStart)];
}

static NSString *MBBracketedProperty(NSString *properties, NSString *name) {
    NSString *marker = [NSString stringWithFormat:@"\"%@\" = <", name];
    NSRange start = [properties rangeOfString:marker];
    if (start.location == NSNotFound) return nil;
    NSUInteger valueStart = start.location + start.length;
    NSRange end = [properties rangeOfString:@">" options:0 range:NSMakeRange(valueStart, properties.length - valueStart)];
    if (end.location == NSNotFound) return nil;
    return [properties substringWithRange:NSMakeRange(valueStart, end.location - valueStart)];
}

static NSArray *MBParsePCIDevices(NSString *text) {
    NSMutableArray *devices = [NSMutableArray array];
    __block NSMutableString *properties = nil;
    __block BOOL collecting = NO;

    void (^flush)(void) = ^{
        if (!collecting || !properties) return;
        NSString *ioname = MBQuotedProperty(properties, @"IOName");
        if (!ioname.length) ioname = MBQuotedProperty(properties, @"name");
        NSString *compatible = MBBracketedProperty(properties, @"compatible");
        if (ioname.length || compatible.length) {
            [devices addObject:@{@"ioname": ioname ?: @"", @"compatible": compatible ?: @""}];
        }
    };

    for (NSString *raw in [text componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
        NSString *line = MBIoregLineWithoutPrefix(raw);
        if ([line hasPrefix:@"+-o "]) {
            flush();
            collecting = ([line rangeOfString:@"<class IOPCIDevice"].location != NSNotFound);
            properties = collecting ? [NSMutableString string] : nil;
        } else if (collecting) {
            [properties appendString:raw];
            [properties appendString:@"\n"];
        }
    }
    flush();
    return devices;
}

static NSNumber *MBIntegerFromIoregValue(NSString *value) {
    NSString *text = MBTrim(value);
    if (!text.length) return nil;
    if ([text hasPrefix:@"<"] && [text hasSuffix:@">"]) {
        text = [text substringWithRange:NSMakeRange(1, text.length - 2)];
        text = [text stringByReplacingOccurrencesOfString:@" " withString:@""];
        if (text.length < 2) return nil;
        // IORegistry numeric properties are stored little-endian. Parse up to
        // four bytes (the property data is typically 4 or 8 bytes) into a
        // host-order integer. layout-id <66000000> is 0x66 = 102.
        NSUInteger byteCount = MIN((NSUInteger)4, text.length / 2);
        uint32_t little = 0;
        for (NSUInteger i = 0; i < byteCount; i++) {
            unichar hi = [text characterAtIndex:i * 2];
            unichar lo = [text characterAtIndex:i * 2 + 1];
            unsigned int high = 0, low = 0;
            if (hi >= '0' && hi <= '9') high = hi - '0';
            else if (hi >= 'a' && hi <= 'f') high = hi - 'a' + 10;
            else if (hi >= 'A' && hi <= 'F') high = hi - 'A' + 10;
            else return nil;
            if (lo >= '0' && lo <= '9') low = lo - '0';
            else if (lo >= 'a' && lo <= 'f') low = lo - 'a' + 10;
            else if (lo >= 'A' && lo <= 'F') low = lo - 'A' + 10;
            else return nil;
            little |= ((uint32_t)((high << 4) | low)) << (8 * i);
        }
        return @(little);
    }
    if ([text hasPrefix:@"0x"] || [text hasPrefix:@"0X"]) {
        unsigned long long parsed = strtoull(text.UTF8String, NULL, 16);
        return @(parsed);
    }
    NSCharacterSet *decimal = [NSCharacterSet decimalDigitCharacterSet];
    if ([text rangeOfCharacterFromSet:[decimal invertedSet]].location == NSNotFound) {
        return @(strtoull(text.UTF8String, NULL, 10));
    }
    return nil;
}

static NSArray *MBIoregValues(NSString *ioregText, NSString *label) {
    NSMutableArray *values = [NSMutableArray array];
    NSArray *lines = [ioregText componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    for (NSString *line in lines) {
        if ([line rangeOfString:label].location == NSNotFound) continue;
        NSRange equals = [line rangeOfString:@"="];
        if (equals.location == NSNotFound) continue;
        NSString *rhs = [line substringFromIndex:equals.location + 1];
        NSNumber *value = MBIntegerFromIoregValue(rhs);
        if (value) [values addObject:value];
    }
    return values;
}

static NSString *MBCodecNameFromID(uint32_t codecID) {
    unsigned vendor = (codecID >> 16) & 0xFFFF;
    unsigned device = codecID & 0xFFFF;
    if (vendor == 0x1013) return [NSString stringWithFormat:@"CS%04X", device];
    if (vendor == 0x10EC) return [NSString stringWithFormat:@"ALC%04X", device];
    if (vendor == 0x11D4) return [NSString stringWithFormat:@"AD%04X", device];
    if (vendor == 0x14F1) return [NSString stringWithFormat:@"CX%04X", device];
    return [NSString stringWithFormat:@"0x%08x", codecID];
}

static NSString *MBNormalizePCI(NSString *name) {
    if (!name.length) return nil;
    if ([name hasPrefix:@"pci"]) name = [name substringFromIndex:3];
    name = [name stringByReplacingOccurrencesOfString:@"," withString:@":"];
    return [name lowercaseString];
}

static NSDictionary *MBWifiLinuxHint(NSString *pci, NSString *modelID) {
    NSString *device = @"";
    NSRange separator = [pci rangeOfString:@":"];
    if (separator.location == NSNotFound) separator = [pci rangeOfString:@","];
    if (separator.location != NSNotFound) device = [[pci substringFromIndex:separator.location + 1] lowercaseString];
    if ([device isEqualToString:@"43a3"]) {
        return @{@"status": @"linux-firmware",
                 @"chipset": @"BCM4350C2",
                 @"driver": @"brcmfmac",
                 @"firmware": @"brcm/brcmfmac4350c2-pcie.bin",
                 @"note": @"BCM4350C2：linux-firmware 已有固件；macOS 不提供 Linux 可用的 clm_blob，部分 5GHz 信道可能受限"};
    }
    if ([device isEqualToString:@"43ba"]) {
        NSArray *noNvramModels = @[@"MacBookPro11,5", @"MacBookPro12,1"];
        NSArray *needsNvramModels = @[@"MacBookPro13,2", @"MacBookPro13,3",
                                      @"MacBookPro14,2", @"MacBookPro14,3"];
        if (modelID && [noNvramModels containsObject:modelID]) {
            return @{@"status": @"linux-firmware",
                     @"chipset": @"BCM43602",
                     @"driver": @"brcmfmac",
                     @"firmware": @"brcm/brcmfmac43602-pcie.bin",
                     @"note": @"BCM43602：linux-firmware 已有固件；本机型项目实测无需板级 NVRAM，使用 brcmfmac，不可用 broadcom-wl"};
        }
        if (modelID && [needsNvramModels containsObject:modelID]) {
            NSString *warning = @"BCM43602：本机型需要板级 NVRAM（含本机 MAC）。macOS 没有 Linux 格式的该 NVRAM，本工具不采集；装机前需另行准备并替换 MAC";
            return @{@"status": @"needs-board-nvram",
                     @"chipset": @"BCM43602",
                     @"driver": @"brcmfmac",
                     @"firmware": @"brcm/brcmfmac43602-pcie.bin",
                     @"warning": warning,
                     @"note": warning};
        }
        NSString *warning = @"BCM43602：是否需要板级 NVRAM 取决于具体机型（11,5/12,1 实测不需要，13,2 等需要）。当前机型未在已知列表中，请先核对；macOS 不提供 Linux 格式的 NVRAM，本工具不采集";
        return @{@"status": @"check-board-nvram",
                 @"chipset": @"BCM43602",
                 @"driver": @"brcmfmac",
                 @"firmware": @"brcm/brcmfmac43602-pcie.bin",
                 @"warning": warning,
                 @"note": warning};
    }
    if ([device isEqualToString:@"43b1"]) {
        return @{@"status": @"linux-firmware",
                 @"chipset": @"BCM4355C1",
                 @"driver": @"brcmfmac",
                 @"firmware": @"brcm/brcmfmac4355c1-pcie.bin",
                 @"note": @"BCM4355：linux-firmware 已有固件"};
    }
    if ([device isEqualToString:@"43a0"]) {
        return @{@"status": @"kernel-driver",
                 @"chipset": @"BCM4360",
                 @"driver": @"broadcom-wl-dkms",
                 @"firmware": [NSNull null],
                 @"note": @"BCM4360：linux-firmware 无固件，brcmfmac 支持有限；使用 broadcom-wl-dkms，勿从 macOS 复制"};
    }
    if ([device isEqualToString:@"4331"]) {
        return @{@"status": @"linux-firmware",
                 @"chipset": @"BCM4360",
                 @"driver": @"brcmfmac",
                 @"firmware": @"brcm/brcmfmac4360-pcie.bin",
                 @"note": @"BCM4360 变体；brcmfmac 支持有限"};
    }
    if ([device isEqualToString:@"4353"]) {
        return @{@"status": @"kernel-driver",
                 @"chipset": @"BCM43224",
                 @"driver": @"broadcom-wl-dkms",
                 @"firmware": [NSNull null],
                 @"note": @"BCM43224（14e4:4353）：CachyOS/chwd 实测使用 broadcom-wl-dkms；不要从 macOS 复制固件"};
    }
    if (!device.length) {
        NSString *warning = @"无法确定 Wi-Fi 所需固件";
        return @{@"status": @"unknown",
                 @"chipset": [NSNull null],
                 @"driver": [NSNull null],
                 @"firmware": [NSNull null],
                 @"warning": warning,
                 @"note": warning};
    }
    NSString *warning = [NSString stringWithFormat:@"未识别的 Broadcom Wi-Fi PCI ID：%@", pci ?: @"unknown"];
    return @{@"status": @"unknown",
             @"chipset": [NSNull null],
             @"driver": [NSNull null],
             @"firmware": [NSNull null],
             @"warning": warning,
             @"note": warning};
}


static NSString *MBTimeStampForPackage(void) {
    return MBFolderTimestamp();
}

@interface MBCollector ()
@property (nonatomic, readwrite, copy) NSArray *warnings;
@property (nonatomic, readwrite, copy) NSString *archiveWarning;
@end

@implementation MBCollector

- (instancetype)init {
    self = [super init];
    if (self) {
        _warnings = @[];
    }
    return self;
}

- (void)notify:(NSString *)message progress:(double)progress {
    if (self.progress) self.progress(message, progress);
}

- (NSString *)currentDirectory {
    return [[NSFileManager defaultManager] currentDirectoryPath];
}

- (NSString *)absolutePath:(NSString *)path {
    if (!path.length) return nil;
    NSString *expanded = path.stringByExpandingTildeInPath;
    if (![expanded isAbsolutePath]) {
        expanded = [[self currentDirectory] stringByAppendingPathComponent:expanded];
    }
    return expanded.stringByStandardizingPath;
}

- (NSMutableDictionary *)scanMachineWithAux:(NSMutableDictionary *)aux
                                   warnings:(NSMutableArray *)warnings {
    NSString *systemProfiler = MBFirstExistingExecutable(@[@"/usr/sbin/system_profiler"]);
    NSString *ioregTool = MBFirstExistingExecutable(@[@"/usr/sbin/ioreg"]);
    NSString *swVers = MBFirstExistingExecutable(@[@"/usr/bin/sw_vers"]);

    NSString *hardware = MBRunTool(systemProfiler, @[@"SPHardwareDataType"], NULL, NULL) ?: @"";
    NSString *display = MBRunTool(systemProfiler, @[@"SPDisplaysDataType"], NULL, NULL) ?: @"";
    NSString *airport = MBRunTool(systemProfiler, @[@"SPAirPortDataType"], NULL, NULL) ?: @"";
    NSString *bluetooth = MBRunTool(systemProfiler, @[@"SPBluetoothDataType"], NULL, NULL) ?: @"";
    NSString *camera = MBRunTool(systemProfiler, @[@"SPCameraDataType"], NULL, NULL) ?: @"";
    NSString *ibridge = MBRunTool(systemProfiler, @[@"SPiBridgeDataType"], NULL, NULL) ?: @"";
    NSString *ioregPCI = MBRunTool(ioregTool, @[@"-r", @"-c", @"IOPCIDevice", @"-l", @"-w0"], NULL, NULL) ?: @"";
    NSString *ioregAll = MBRunTool(ioregTool, @[@"-l", @"-w0"], NULL, NULL) ?: @"";
    NSString *macOSVersion = MBTrim(MBRunTool(swVers, @[@"-productVersion"], NULL, NULL));
    NSString *macOSBuild = MBTrim(MBRunTool(swVers, @[@"-buildVersion"], NULL, NULL));
    if (!macOSVersion.length) macOSVersion = @"unknown";
    if (!macOSBuild.length) macOSBuild = @"unknown";

    NSString *modelID = MBSysctlString("hw.model") ?: @"unknown";
    NSString *modelSlug = MBModelSlug(modelID);
    NSString *cpu = MBSysctlString("machdep.cpu.brand_string");
    if (!cpu.length) cpu = MBValueAfterColon(hardware, @"Processor Name");
    NSNumber *memoryBytes = MBSysctlUInt64("hw.memsize");
    NSNumber *cpuCount = MBSysctlUInt64("hw.ncpu");
    NSString *architecture = MBSysctlString("hw.machine");

    NSArray *gpus = MBUniqueValues(MBValuesAfterColon(display, @"Chipset Model"));
    NSArray *resolutions = MBUniqueValues(MBValuesAfterColon(display, @"Resolution"));
    NSArray *pciDevices = MBParsePCIDevices(ioregPCI);

    NSString *wifiPCI = nil;
    BOOL has1570 = NO;
    BOOL hasT2Bridge = NO;
    for (NSDictionary *device in pciDevices) {
        NSString *ioname = device[@"ioname"];
        NSString *compatible = device[@"compatible"];
        if (!wifiPCI.length && [compatible rangeOfString:@"ARPT"].location != NSNotFound &&
            [ioname hasPrefix:@"pci"]) {
            wifiPCI = MBNormalizePCI(ioname);
        }
        if ([ioname isEqualToString:@"pci14e4,1570"]) has1570 = YES;
        if ([ioname isEqualToString:@"pci106b,1801"] ||
            [ioname isEqualToString:@"pci106b,1802"] ||
            [ioname isEqualToString:@"pci106b,1803"]) {
            hasT2Bridge = YES;
        }
    }

    BOOL ibridgeT2 = [ibridge rangeOfString:@"Apple T2" options:NSCaseInsensitiveSearch].location != NSNotFound;
    BOOL ibridgeT1 = [ibridge rangeOfString:@"Apple T1" options:NSCaseInsensitiveSearch].location != NSNotFound;
    BOOL isT1 = ibridgeT1 || (!ibridgeT2 && MBModelIsT1(modelID));
    BOOL isT2 = NO;
    if (ibridgeT2) isT2 = YES;
    else if (!isT1) {
        if (MBModelIsT2(modelID)) isT2 = YES;
        else if (hasT2Bridge) isT2 = YES;
    }
    if (isT1) isT2 = NO;

    NSString *wifiChipset = MBValueAfterColon(airport, @"Chipset");
    NSString *wifiCardType = MBValueAfterColon(airport, @"Card Type");

    NSDictionary *wifiHint = nil;
    if (!isT2) {
        if (wifiPCI.length) {
            wifiHint = MBWifiLinuxHint(wifiPCI, modelID);
            if (wifiHint[@"warning"] && wifiHint[@"warning"] != [NSNull null]) {
                [warnings addObject:wifiHint[@"warning"]];
            }
        } else {
            wifiHint = @{@"status": @"unknown", @"driver": [NSNull null],
                         @"firmware": [NSNull null], @"note": @"未找到 Wi-Fi PCI 设备"};
            [warnings addObject:@"未找到 Wi-Fi PCI 设备，无法判断 Linux Wi-Fi 固件需求"];
        }
    }

    if (!wifiChipset.length && wifiHint[@"chipset"] && wifiHint[@"chipset"] != [NSNull null]) {
        wifiChipset = wifiHint[@"chipset"];
    }

    NSString *btChipset = MBValueAfterColon(bluetooth, @"Chipset");
    if (btChipset.length) btChipset = [btChipset stringByReplacingOccurrencesOfString:@"BCM_" withString:@"BCM"];
    if (wifiChipset.length) wifiChipset = [wifiChipset stringByReplacingOccurrencesOfString:@"BCM_" withString:@"BCM"];
    if (btChipset.length && ![[btChipset uppercaseString] hasPrefix:@"BCM"]) {
        unichar first = [btChipset characterAtIndex:0];
        if (first >= '0' && first <= '9') btChipset = [@"BCM" stringByAppendingString:btChipset];
    }
    NSString *btTransport = [MBValueAfterColon(bluetooth, @"Transport") lowercaseString];
    if (!btChipset.length) btChipset = nil;
    if (!btTransport.length) btTransport = nil;

    NSArray *codecValues = MBIoregValues(ioregAll, @"IOHDACodecVendorID");
    uint32_t selectedCodec = 0;
    for (NSNumber *value in codecValues) {
        uint32_t codec = [value unsignedIntValue];
        if (codec == 0) continue;
        if (selectedCodec == 0) selectedCodec = codec;
        if (((codec >> 16) & 0xFFFF) == 0x1013) {
            selectedCodec = codec;
            break;
        }
    }
    NSArray *layoutValues = MBIoregValues(ioregAll, @"layout-id");
    NSNumber *layoutID = nil;
    for (NSNumber *value in layoutValues) {
        if ([value unsignedIntValue] != 0) {
            layoutID = value;
            break;
        }
    }
    NSString *audioCodec = nil;
    if (selectedCodec) audioCodec = MBCodecNameFromID(selectedCodec);
    else if (isT2) audioCodec = @"T2";
    NSString *audioCodecID = selectedCodec ? [NSString stringWithFormat:@"0x%08x", selectedCodec] : nil;

    NSString *bootROM = MBValueAfterColon(hardware, @"Boot ROM Version");
    NSString *systemFirmware = MBValueAfterColon(hardware, @"System Firmware Version");
    if (!bootROM.length && !isT2 && systemFirmware.length) bootROM = systemFirmware;
    NSString *smcVersion = MBValueAfterColon(hardware, @"SMC Version (system)");
    if (!smcVersion.length) smcVersion = MBValueAfterColon(hardware, @"SMC Version (processor)");
    NSString *modelFamily = MBValueAfterColon(hardware, @"Model Name") ?: modelID;
    NSString *modelIdentifier = MBValueAfterColon(hardware, @"Model Identifier") ?: modelID;

    BOOL cameraPresent = (camera.length && [camera rangeOfString:@"Model ID"].location != NSNotFound);
    BOOL cameraUVCWord = [camera rangeOfString:@"uvc" options:NSCaseInsensitiveSearch].location != NSNotFound;
    NSString *cameraTransport = @"none";
    if (has1570) cameraTransport = @"facetimehd";
    else if (cameraPresent && (isT2 || isT1)) cameraTransport = @"uvc";
    else if (cameraPresent && cameraUVCWord) cameraTransport = @"uvc";
    else if (cameraPresent) {
        cameraTransport = @"unknown";
        [warnings addObject:@"检测到摄像头，但无法判断是否需要从 macOS 提取固件"];
    }
    NSString *cameraPCI = has1570 ? @"14e4:1570" : @"none";

    NSString *macOSMajorString = [macOSVersion componentsSeparatedByString:@"."].firstObject;
    NSInteger macOSMajor = [macOSMajorString integerValue];
    BOOL t2BluetoothNeedsFirmware = NO;
    if (isT2) {
        if ([modelID isEqualToString:@"MacBookPro15,4"] ||
            [modelID isEqualToString:@"MacBookPro16,3"] ||
            [modelID isEqualToString:@"MacBookAir9,1"]) {
            t2BluetoothNeedsFirmware = YES;
            [warnings addObject:@"此 T2 机型的 Linux 蓝牙还需要 T2 蓝牙固件；本工具不采集蓝牙固件，请另行用 t2linux firmware.sh 或后续版本补充"];
        }
    }

    if ([cpu hasPrefix:@"Apple "]) {
        [warnings addObject:@"检测到 Apple Silicon Mac；本工具只面向 Intel Mac，结果未验证"];
    }

    NSMutableDictionary *machine = [NSMutableDictionary dictionary];
    machine[@"model_id"] = modelID;
    machine[@"model_slug"] = modelSlug;
    machine[@"model_identifier"] = modelIdentifier;
    machine[@"model_name"] = modelFamily;
    machine[@"model_year"] = [NSNull null];
    machine[@"macos_version"] = macOSVersion;
    machine[@"macos_build"] = macOSBuild;
    machine[@"macos_major"] = @(macOSMajor);
    machine[@"architecture"] = MBOrNull(architecture);
    machine[@"cpu"] = MBOrNull(cpu);
    machine[@"cpu_cores"] = MBOrNull(cpuCount);
    machine[@"memory_bytes"] = MBOrNull(memoryBytes);
    machine[@"memory_gib"] = memoryBytes ? @([memoryBytes doubleValue] / 1024.0 / 1024.0 / 1024.0) : [NSNull null];
    machine[@"gpu"] = gpus;
    machine[@"display"] = resolutions;
    machine[@"boot_rom_version"] = MBOrNull(bootROM);
    machine[@"system_firmware_version"] = MBOrNull(systemFirmware);
    machine[@"smc_version"] = MBOrNull(smcVersion);
    machine[@"t2"] = @(isT2);
    machine[@"t1"] = @(isT1);
    machine[@"wifi_pci"] = MBOrNull(wifiPCI);
    machine[@"wifi_chipset"] = MBOrNull(wifiChipset);
    machine[@"wifi_card_type"] = MBOrNull(wifiCardType);
    machine[@"wifi_linux"] = wifiHint ?: @{@"status": @"unknown", @"driver": [NSNull null],
                                         @"firmware": [NSNull null], @"note": @"T2 机型见本包 firmware/wifi-map.tsv"};
    machine[@"bluetooth_chipset"] = MBOrNull(btChipset);
    machine[@"bluetooth_transport"] = MBOrNull(btTransport);
    machine[@"audio_codec"] = MBOrNull(audioCodec);
    machine[@"audio_codec_id"] = MBOrNull(audioCodecID);
    machine[@"audio_layout_id"] = MBOrNull(layoutID);
    machine[@"camera_pci"] = cameraPCI;
    machine[@"camera_transport"] = cameraTransport;
    machine[@"serial_collected"] = @NO;

    if (isT2) {
        machine[@"wifi_linux"] = @{@"status": @"macos-firmware-required",
                                   @"driver": @"brcmfmac",
                                   @"firmware": @"见 firmware/wifi-map.tsv",
                                   @"note": @"T2 机型必须使用 macOS 的 apple 变体；本包仅收集 RequestedFiles 明确请求的文件"};
    }

    aux[@"ioreg_all"] = ioregAll;
    aux[@"t2"] = @(isT2);
    aux[@"t1"] = @(isT1);
    aux[@"camera_transport"] = cameraTransport;
    aux[@"camera_pci"] = cameraPCI;
    aux[@"t2_bluetooth_needs_firmware"] = @(t2BluetoothNeedsFirmware);
    aux[@"model_id"] = modelID;
    aux[@"bluetooth_chipset"] = MBOrNull(btChipset);
    aux[@"bluetooth_transport"] = MBOrNull(btTransport);
    aux[@"macos_major"] = @(macOSMajor);
    return machine;
}

- (NSString *)outputBaseNameForSlug:(NSString *)slug {
    return [NSString stringWithFormat:@"MacBook-%@-%@", slug, MBTimeStampForPackage()];
}

- (NSString *)chooseUniquePathInParent:(NSString *)parent baseName:(NSString *)baseName {
    NSFileManager *fm = [NSFileManager defaultManager];
    for (NSUInteger suffix = 0; suffix < 1000; suffix++) {
        NSString *name = suffix == 0 ? baseName : [NSString stringWithFormat:@"%@-%lu", baseName, (unsigned long)suffix + 1];
        NSString *candidate = [parent stringByAppendingPathComponent:name];
        NSString *zip = [candidate stringByAppendingString:@".zip"];
        if (![fm fileExistsAtPath:candidate] && ![fm fileExistsAtPath:zip]) return candidate;
    }
    return nil;
}

- (NSString *)createTemporaryDirectoryNear:(NSString *)finalPath error:(NSError **)error {
    NSString *parent = [finalPath stringByDeletingLastPathComponent];
    NSString *leaf = finalPath.lastPathComponent;
    NSFileManager *fm = [NSFileManager defaultManager];
    for (NSUInteger attempt = 0; attempt < 1000; attempt++) {
        NSString *name = [NSString stringWithFormat:@".%@.tmp.%d.%lu", leaf, (int)getpid(), (unsigned long)attempt];
        NSString *candidate = [parent stringByAppendingPathComponent:name];
        if ([fm fileExistsAtPath:candidate]) continue;
        NSError *mkdirError = nil;
        if (![fm createDirectoryAtPath:candidate withIntermediateDirectories:YES attributes:nil error:&mkdirError]) {
            if (error) *error = mkdirError;
            return nil;
        }
        chmod(candidate.fileSystemRepresentation, 0700);
        return candidate;
    }
    if (error) *error = MBCollectorError(@"无法创建临时输出目录");
    return nil;
}

- (void)removeDirectoryQuietly:(NSString *)path {
    if (path.length) {
        [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
    }
}

- (NSString *)manifestRow:(NSString *)component status:(NSString *)status file:(NSString *)file
              linuxTarget:(NSString *)linuxTarget source:(NSString *)source
                    sha256:(NSString *)sha note:(NSString *)note {
    return [NSString stringWithFormat:@"%@\t%@\t%@\t%@\t%@\t%@\t%@\n",
            MBTSVField(component), MBTSVField(status), MBTSVField(file ?: @"-"),
            MBTSVField(linuxTarget ?: @"-"), MBTSVField(source ?: @"-"),
            MBTSVField(sha ?: @"-"), MBTSVField(note ?: @"")];
}

- (NSString *)summaryForMachine:(NSDictionary *)machine
                        firmware:(NSDictionary *)firmware
                        warnings:(NSArray *)warnings
                      packageName:(NSString *)packageName {
    NSMutableString *summary = [NSMutableString string];
    [summary appendFormat:@"# %@ 硬件摘要\n\n", machine[@"model_id"]];
    [summary appendFormat:@"- 采集时间：%@\n", MBISO8601Timestamp()];
    [summary appendFormat:@"- 采集工具：Intel Mac 机型适配实用工具 %@\n", MBCollectorVersion];
    [summary appendFormat:@"- 输出包：`%@`\n", packageName];
    [summary appendFormat:@"- 状态：%@\n\n", warnings.count ? @"部分完成（有警告）" : @"完成"];
    [summary appendString:@"## 机型与系统\n\n"];
    [summary appendString:@"| 项目 | 值 |\n|---|---|\n"];
    [summary appendFormat:@"| 机型标识 | %@ |\n", MBMarkdownCell(machine[@"model_id"])];
    [summary appendFormat:@"| 机型名称（系统值） | %@ |\n", MBMarkdownCell(machine[@"model_name"])];
    [summary appendFormat:@"| macOS | %@ (%@) |\n", MBMarkdownCell(machine[@"macos_version"]), MBMarkdownCell(machine[@"macos_build"])];
    [summary appendFormat:@"| 架构 | %@ |\n", MBMarkdownCell(machine[@"architecture"])];
    [summary appendFormat:@"| T2 / T1 | %@ / %@ |\n", [machine[@"t2"] boolValue] ? @"是" : @"否", [machine[@"t1"] boolValue] ? @"是" : @"否"];
    [summary appendFormat:@"| CPU | %@ |\n", MBMarkdownCell(machine[@"cpu"])];
    [summary appendFormat:@"| 内存 | %@ GiB |\n", MBValueOrUnknown(machine[@"memory_gib"])];
    [summary appendFormat:@"| GPU | %@ |\n", MBMarkdownCell(machine[@"gpu"])];
    [summary appendFormat:@"| 显示 | %@ |\n", MBMarkdownCell(machine[@"display"])];
    [summary appendFormat:@"| Boot ROM / 系统固件 | %@ / %@ |\n", MBMarkdownCell(machine[@"boot_rom_version"]), MBMarkdownCell(machine[@"system_firmware_version"])];
    [summary appendFormat:@"| SMC | %@ |\n", MBMarkdownCell(machine[@"smc_version"])];
    [summary appendString:@"\n## 关键部件\n\n"];
    [summary appendString:@"| 项目 | 值 |\n|---|---|\n"];
    [summary appendFormat:@"| Wi-Fi PCI | %@ |\n", MBMarkdownCell(machine[@"wifi_pci"])];
    [summary appendFormat:@"| Wi-Fi 芯片 | %@ |\n", MBMarkdownCell(machine[@"wifi_chipset"])];
    [summary appendFormat:@"| Linux Wi-Fi 提示 | %@ |\n", MBMarkdownCell(machine[@"wifi_linux"][@"note"])];
    [summary appendFormat:@"| 蓝牙芯片 / 传输 | %@ / %@ |\n", MBMarkdownCell(machine[@"bluetooth_chipset"]), MBMarkdownCell(machine[@"bluetooth_transport"])];
    [summary appendFormat:@"| 音频 codec / layout | %@ / %@ |\n", MBMarkdownCell(machine[@"audio_codec"]), MBMarkdownCell(machine[@"audio_layout_id"])];
    [summary appendFormat:@"| 摄像头 PCI / 传输 | %@ / %@ |\n", MBMarkdownCell(machine[@"camera_pci"]), MBMarkdownCell(machine[@"camera_transport"])];
    [summary appendString:@"\n## 固件采集\n\n"];
    [summary appendFormat:@"- **T2 Wi-Fi**：%@\n", MBHumanStatus(firmware[@"wifi_t2"][@"status"])];
    [summary appendFormat:@"- **FaceTime HD**：%@\n", MBHumanStatus(firmware[@"facetimehd"][@"status"])];
    [summary appendFormat:@"- **蓝牙固件**：%@\n", MBHumanStatus(firmware[@"bluetooth"][@"status"])];
    [summary appendString:@"\n只收集本机使用、且 Linux 需要的文件；EFI/SMC、NFC、iBridge、SSD 控制器、全量 `/usr/share/firmware` 等不在本包内。\n"];
    if (warnings.count) {
        [summary appendString:@"\n## 警告\n\n"];
        for (NSString *warning in warnings) {
            [summary appendFormat:@"- %@\n", warning];
        }
    }
    [summary appendString:@"\n> 本包不包含序列号或 UUID。T2 的板级 NVRAM 含本机 Wi‑Fi MAC，仅限本机使用，勿公开分发。\n"];
    return summary;
}

- (NSString *)firmwareReadmeForMachine:(NSDictionary *)machine
                               firmware:(NSDictionary *)firmware
                               warnings:(NSArray *)warnings
                             packageName:(NSString *)packageName {
    NSMutableString *readme = [NSMutableString string];
    [readme appendFormat:@"# 固件说明 — %@\n\n", machine[@"model_id"]];
    [readme appendString:@"本目录只保存 Linux 安装时需要从 macOS 取得的固件。它不是全量固件备份。\n\n"];
    [readme appendString:@"## 结论\n\n"];
    [readme appendFormat:@"- T2 Wi-Fi：%@\n", MBHumanStatus(firmware[@"wifi_t2"][@"status"])];
    [readme appendFormat:@"- FaceTime HD：%@\n", MBHumanStatus(firmware[@"facetimehd"][@"status"])];
    [readme appendFormat:@"- 蓝牙：%@\n", MBValueOrUnknown(firmware[@"bluetooth"][@"note"])];
    if ([machine[@"t2"] boolValue]) {
        [readme appendString:@"\nT2 Wi-Fi 的 Apple 变体名称由 `wifi-map.tsv` 记录，源文件在 `macos-only/share-firmware/wifi/`。Linux 端现有脚本会同时安装 apple 变体和裸名。\n"];
    }
    if ([machine[@"camera_transport"] isEqualToString:@"facetimehd"]) {
        [readme appendString:@"\nBCM1570 摄像头固件在 `facetimehd/firmware.bin`，供 `facetimehd` 驱动使用。\n"];
    }
    [readme appendString:@"\n## 未采集的内容\n\n"];
    [readme appendString:@"- 与本机 Wi‑Fi/蓝牙/摄像头/音频无关的 Broadcom、Intel、iBridge、NFC 等固件；\n"];
    [readme appendString:@"- EFI/SMC 胶囊、T2 t302、SSD 控制器、Firmware.scap；\n"];
    [readme appendString:@"- 完整 `/usr/share/firmware`、完整 `KernelCollections` 或整个 kext 目录。\n"];
    [readme appendString:@"\n这些内容需要时请使用项目中的 `dump-all-firmware.sh` 等全量工具，本工具不替代它们。\n"];
    if ([machine[@"t2"] boolValue]) {
        [readme appendString:@"\n## 隐私与版权\n\n`macos-only/share-firmware/wifi/` 中的 NVRAM 文件含本机 Wi‑Fi MAC。固件为 Apple 版权，仅限本机个人使用，勿公开分发或上传。\n"];
    }
    [readme appendString:@"\n## 导入现有安装器\n\n把本包的 `firmware/` 内容放入 `models/<slug>/firmware/`，现有 CachyOS 安装脚本即可使用：\n\n"];
    [readme appendString:@"- T2：`scripts/cachyos/install-t2-wifi-firmware.sh` 读取 `firmware/wifi-map.tsv` 与 `firmware/macos-only/`；\n"];
    [readme appendString:@"- 摄像头：`scripts/cachyos/install-facetimehd.sh` 按机型配置读取 `firmware/facetimehd/firmware.bin`；\n"];
    [readme appendString:@"- 非 T2 Wi‑Fi 和蓝牙通常由 `linux-firmware`、内核驱动或 `broadcom-wl` 提供，本包不搬运这些文件。\n"];
    if (warnings.count) {
        [readme appendString:@"\n## 警告\n\n"];
        for (NSString *warning in warnings) [readme appendFormat:@"- %@\n", warning];
    }
    [readme appendString:@"\n校验：在本包根目录运行 `sha256sum -c SHA256SUMS`（macOS 可用 `shasum -a 256 -c SHA256SUMS`）。\n"];
    return readme;
}

- (NSString *)packageReadmeForMachine:(NSDictionary *)machine
                              firmware:(NSDictionary *)firmware
                              warnings:(NSArray *)warnings
                           packageName:(NSString *)packageName {
    NSMutableString *readme = [NSMutableString string];
    [readme appendFormat:@"# Intel Mac 机型适配采集包 — %@\n\n", machine[@"model_id"]];
    [readme appendFormat:@"采集时间：%@  \n工具：Intel Mac 机型适配实用工具 %@  \n状态：%@\n\n",
     MBISO8601Timestamp(), MBCollectorVersion, warnings.count ? @"部分完成（有警告）" : @"完成"];
    [readme appendString:@"这个包由目标 Mac 本地生成，只读、不联网、不需要管理员密码、不采集序列号或 UUID。\n\n"];
    [readme appendString:@"## 文件\n\n"];
    [readme appendString:@"| 路径 | 内容 |\n|---|---|\n"];
    [readme appendString:@"| `summary.md` | 机型与固件结论摘要（`hardware/summary.md` 是同一份副本） |\n"];
    [readme appendString:@"| `facts.json` | 结构化事实（`hardware/facts.json` 是同一份副本） |\n"];
    [readme appendString:@"| `firmware/manifest.tsv` | 逐部件固件结论与 Linux 目标名 |\n"];
    [readme appendString:@"| `firmware/wifi-map.tsv` | T2 Wi‑Fi 源文件到 Linux 文件名的映射（仅 T2 有内容） |\n"];
    [readme appendString:@"| `firmware/macos-only/` | 仅本机请求的 T2 Wi‑Fi 源文件 |\n"];
    [readme appendString:@"| `firmware/facetimehd/` | BCM1570 摄像头固件（仅适用机型） |\n"];
    [readme appendString:@"\n`hardware/` 中的副本可直接连同 `firmware/` 放进 `models/<slug>/`，便于现有脚本和机型库使用。\n\n"];
    [readme appendString:@"## 范围\n\n"];
    [readme appendString:@"- 只取机型基本信息和 Linux 安装真正需要的固件；\n"];
    [readme appendString:@"- 不做全量固件备份，不取 EFI/SMC、NFC、iBridge、SSD 控制器或无关 Broadcom 固件；\n"];
    [readme appendString:@"- 不安装或修改任何驱动、固件、NVRAM、EFI；\n"];
    [readme appendString:@"- 不调用 Python、strings、Homebrew 或 Xcode。\n\n"];
    [readme appendString:@"## 使用\n\n"];
    [readme appendString:@"1. 校验：macOS 用 `shasum -a 256 -c SHA256SUMS`，Linux 用 `sha256sum -c SHA256SUMS`；\n"];
    [readme appendString:@"2. 按 `firmware/manifest.tsv` 查看每个部件是否需要安装；\n"];
    [readme appendString:@"3. 需要并入机型库时，把 `hardware/` 与 `firmware/` 复制到 `models/<slug>/`；T2 Wi‑Fi 和摄像头可继续使用现有安装脚本；\n"];
    [readme appendString:@"4. `firmware/macos-only/`、摄像头固件都是 Apple 版权材料，仅限本机个人使用。\n"];
    if (warnings.count) {
        [readme appendString:@"\n## 警告\n\n"];
        for (NSString *warning in warnings) [readme appendFormat:@"- %@\n", warning];
    }
    [readme appendString:@"\n如果本包中的固件没有覆盖你所需的部件，请先看警告和 `firmware/manifest.tsv`；不要把它当作全量备份使用。\n"];
    return readme;
}

- (NSString *)collectIntoParent:(NSString *)parent
                      exactPath:(NSString *)exactPath
                           error:(NSError **)error {
    NSMutableArray *warnings = [NSMutableArray array];
    NSMutableDictionary *aux = [NSMutableDictionary dictionary];
    NSError *localError = nil;

    [self notify:@"读取机型与硬件信息" progress:0.05];
    NSMutableDictionary *machine = [self scanMachineWithAux:aux warnings:warnings];

    NSString *slug = machine[@"model_slug"];
    NSString *parentAbs = [self absolutePath:parent];
    if (!parentAbs.length) {
        if (error) *error = MBCollectorError(@"输出父目录为空");
        self.warnings = warnings;
        return nil;
    }
    NSFileManager *fm = [NSFileManager defaultManager];
    if (![fm createDirectoryAtPath:parentAbs withIntermediateDirectories:YES attributes:nil error:&localError]) {
        if (error) *error = localError;
        self.warnings = warnings;
        return nil;
    }

    NSString *finalPath = nil;
    if (exactPath.length) {
        finalPath = [self absolutePath:exactPath];
        if ([fm fileExistsAtPath:finalPath] || [fm fileExistsAtPath:[finalPath stringByAppendingString:@".zip"]]) {
            if (error) *error = MBCollectorError([NSString stringWithFormat:@"输出路径已存在：%@", finalPath]);
            self.warnings = warnings;
            return nil;
        }
    } else {
        finalPath = [self chooseUniquePathInParent:parentAbs baseName:[self outputBaseNameForSlug:slug]];
        if (!finalPath.length) {
            if (error) *error = MBCollectorError(@"无法生成唯一的输出目录名");
            self.warnings = warnings;
            return nil;
        }
    }
    NSString *packageName = finalPath.lastPathComponent;

    NSNumber *t2Number = aux[@"t2"];
    BOOL isT2 = [t2Number boolValue];
    NSString *cameraTransport = aux[@"camera_transport"];
    BOOL t2BluetoothNeedsFirmware = [aux[@"t2_bluetooth_needs_firmware"] boolValue];
    NSString *ioregAll = aux[@"ioreg_all"];

    NSMutableArray *wifiItems = [NSMutableArray array];
    NSMutableString *wifiMap = [NSMutableString stringWithString:@"role\tsource\tlinux_name\tsha256\trequested\tnote\n"];
    NSString *requestedLine = nil;
    NSString *t2Status = @"not_applicable";
    NSArray *t2Warnings = @[];

    if (isT2) {
        [self notify:@"读取 T2 Wi-Fi RequestedFiles" progress:0.28];
        requestedLine = MBFindRequestedFilesLine(ioregAll);
        aux[@"requested_line"] = MBOrNull(requestedLine);
        NSDictionary *requested = requestedLine ? MBParseRequestedFilesLine(requestedLine) : @{};
        if (!requestedLine.length) {
            t2Status = @"unavailable";
            [warnings addObject:@"T2：未从 ioreg 读取到 RequestedFiles，未采集 Wi-Fi 固件"];
        } else if (!requested.count) {
            t2Status = @"unavailable";
            [warnings addObject:@"T2：RequestedFiles 内容无法解析，未采集 Wi-Fi 固件"];
        } else {
            NSError *planError = nil;
            NSArray *plan = MBT2WifiPlan(@"/usr/share/firmware/wifi", requested, &t2Warnings, &planError);
            if (!plan) {
                t2Status = @"unavailable";
                [warnings addObject:[NSString stringWithFormat:@"T2 Wi-Fi：%@", planError.localizedDescription ?: @"采集失败"]];
            } else {
                [wifiItems addObjectsFromArray:plan];
                for (NSString *warning in t2Warnings) [warnings addObject:warning];
                if (t2Warnings.count) t2Status = @"incomplete";
                else t2Status = @"collected";
                for (MBT2WifiItem *item in wifiItems) {
                    NSString *source = [NSString stringWithFormat:@"share-firmware/wifi/%@", item.sourceRel];
                    [wifiMap appendFormat:@"%@\t%@\t%@\t%@\tyes\t%@\n",
                     MBTSVField(item.role), MBTSVField(source), MBTSVField(item.linuxName),
                     MBTSVField(item.sha256), MBTSVField(item.note)];
                }
                if (!wifiItems.count) {
                    t2Status = @"unavailable";
                    [warnings addObject:@"T2 Wi-Fi：没有可采集的请求文件"];
                }
                if (wifiItems.count && machine[@"wifi_chipset"] == [NSNull null]) {
                    MBT2WifiItem *first = wifiItems.firstObject;
                    NSString *chipDir = [first.sourceRel componentsSeparatedByString:@"/"].firstObject;
                    NSRange sRange = [chipDir rangeOfString:@"__s-"];
                    if ([chipDir hasPrefix:@"C-"] && sRange.location != NSNotFound) {
                        NSString *chip = [chipDir substringWithRange:NSMakeRange(2, sRange.location - 2)];
                        NSString *rev = [chipDir substringFromIndex:sRange.location + 4];
                        machine[@"wifi_chipset"] = [[NSString stringWithFormat:@"BCM%@%@", chip, rev] uppercaseString];
                    }
                }
            }
        }
    }
    (void)requestedLine;

    [self notify:@"检查 FaceTime HD 摄像头固件" progress:0.40];
    NSData *cameraData = nil;
    NSString *cameraSource = nil;
    NSString *cameraStatus = @"not_required";
    NSString *cameraSHA = nil;
    BOOL cameraKnown = NO;
    NSError *cameraError = nil;
    if ([cameraTransport isEqualToString:@"facetimehd"]) {
        cameraData = MBExtractCameraFirmware(&cameraSource, &cameraError);
        if (cameraData) {
            cameraSHA = MBSHA256Hex(cameraData);
            cameraKnown = [cameraSHA isEqualToString:MBKnownCameraFirmwareSHA256];
            if (cameraKnown) {
                cameraStatus = @"collected";
            } else {
                cameraStatus = @"collected-unverified";
                [warnings addObject:[NSString stringWithFormat:
                    @"BCM1570 摄像头固件未通过项目已验证的 5.60.0（S2ISP 1.57.00）哈希校验（实际 SHA-256：%@）。本包保留该文件仅供排查，装机时请优先使用已验证的 1.57.00，不要直接替换。",
                    cameraSHA ?: @"(unavailable)"]];
            }
        } else {
            cameraStatus = @"unavailable";
            [warnings addObject:[NSString stringWithFormat:@"BCM1570 摄像头固件提取失败：%@",
                                 cameraError.localizedDescription ?: @"未找到固件"]];
        }
    } else if ([cameraTransport isEqualToString:@"uvc"] || [cameraTransport isEqualToString:@"none"]) {
        cameraStatus = @"not_required";
    } else {
        cameraStatus = @"unknown";
    }

    NSString *wifiMacNote = nil;
    if (isT2) wifiMacNote = @"T2 板级 NVRAM 含本机 Wi-Fi MAC，勿公开。";
    NSMutableDictionary *firmware = [NSMutableDictionary dictionary];
    NSMutableArray *t2FileFacts = [NSMutableArray array];
    for (MBT2WifiItem *item in wifiItems) {
        [t2FileFacts addObject:@{@"role": item.role,
                                 @"requested": item.requestedRel,
                                 @"source": item.sourceRel,
                                 @"linux_name": item.linuxName,
                                 @"sha256": item.sha256}];
    }
    firmware[@"wifi_t2"] = @{@"status": t2Status,
                              @"files": t2FileFacts,
                              @"requested_files_line": MBOrNull(aux[@"requested_line"]),
                              @"note": wifiMacNote ?: [NSNull null]};
    firmware[@"facetimehd"] = cameraStatus.length ? @{
        @"status": cameraStatus,
        @"file": cameraData ? @"facetimehd/firmware.bin" : [NSNull null],
        @"source": cameraSource ?: [NSNull null],
        @"sha256": MBOrNull(cameraSHA),
        @"known_hash": cameraData ? @(cameraKnown) : [NSNull null],
        @"note": ([cameraTransport isEqualToString:@"facetimehd"] && cameraData) ?
                 (cameraKnown ? @"BCM1570 ISP 固件；与项目已验证的 5.60.0 哈希一致" :
                               @"BCM1570 ISP 固件；未通过项目已验证的 5.60.0 哈希校验") :
                 ([cameraTransport isEqualToString:@"uvc"] ? @"UVC 摄像头由 uvcvideo 驱动，无需 facetimehd 固件" :
                  ([cameraTransport isEqualToString:@"none"] ? @"本机未检测到内置摄像头" : [NSNull null]))
    } : @{@"status": @"unknown"};
    firmware[@"bluetooth"] = @{@"status": t2BluetoothNeedsFirmware ? @"needs-manual-firmware" : @"not_required",
                               @"note": isT2 ? (t2BluetoothNeedsFirmware ? @"此 T2 机型需要额外的 T2 蓝牙固件；本工具不采集" : @"T2 蓝牙走芯片 ROM；不需要 macOS 固件") : @"蓝牙由内核/UART/USB 驱动；不要从 macOS 复制 .hex/.dfu/.hcd"};
    firmware[@"t2"] = @(isT2);

    NSMutableDictionary *facts = [NSMutableDictionary dictionary];
    facts[@"schema_version"] = @1;
    facts[@"collector"] = @{@"name": @"Intel Mac 机型适配实用工具",
                             @"version": MBCollectorVersion,
                             @"bundle_id": MBCollectorBundleIdentifier};
    facts[@"collected_at"] = MBISO8601Timestamp();
    facts[@"package_name"] = packageName;
    facts[@"machine"] = machine;
    facts[@"firmware"] = firmware;
    facts[@"warnings"] = warnings;
    facts[@"status"] = warnings.count ? @"partial" : @"complete";

    NSString *factsJSON = MBJSONString(facts, &localError);
    if (!factsJSON) {
        if (error) *error = localError ?: MBCollectorError(@"无法生成 facts.json");
        self.warnings = warnings;
        return nil;
    }
    NSString *summary = [self summaryForMachine:machine firmware:firmware warnings:warnings packageName:packageName];
    NSString *firmwareReadme = [self firmwareReadmeForMachine:machine firmware:firmware warnings:warnings packageName:packageName];
    NSString *packageReadme = [self packageReadmeForMachine:machine firmware:firmware warnings:warnings packageName:packageName];

    NSMutableArray *manifestRows = [NSMutableArray array];
    NSString *manifest = @"component\tstatus\tfile\tlinux_target\tsource\tsha256\tnote\n";
    NSMutableString *manifestBuffer = [NSMutableString stringWithString:manifest];

    if (isT2) {
        for (MBT2WifiItem *item in wifiItems) {
            NSString *file = [NSString stringWithFormat:@"share-firmware/wifi/%@", item.sourceRel];
            NSString *source = [NSString stringWithFormat:@"/usr/share/firmware/wifi/%@", item.requestedRel];
            [manifestRows addObject:[self manifestRow:item.component status:@"yes" file:file
                                           linuxTarget:[NSString stringWithFormat:@"brcm/%@", item.linuxName]
                                                source:source sha256:item.sha256 note:item.note]];
        }
        if (!wifiItems.count) {
            [manifestRows addObject:[self manifestRow:@"wifi" status:@"error" file:@"-" linuxTarget:@"-" source:@"macOS /usr/share/firmware/wifi" sha256:@"-" note:(requestedLine ? @"RequestedFiles 中没有可采集的文件" : @"未取得 RequestedFiles")]];
        }
    } else {
        NSDictionary *hint = machine[@"wifi_linux"];
        [manifestRows addObject:[self manifestRow:@"wifi" status:@"no" file:@"-" linuxTarget:(hint[@"firmware"] == [NSNull null] ? (hint[@"driver"] ?: @"-") : hint[@"firmware"]) source:@"linux-firmware / 内核驱动" sha256:@"-" note:hint[@"note"] ?: @"不适用"]];
    }

    [manifestRows addObject:[self manifestRow:@"bluetooth" status:(t2BluetoothNeedsFirmware ? @"missing" : @"no") file:@"-" linuxTarget:@"-" source:@"macOS /usr/share/firmware/bluetooth" sha256:@"-" note:([machine[@"t2"] boolValue] ? (t2BluetoothNeedsFirmware ? @"需要 T2 蓝牙固件；本工具不采集" : @"T2 使用芯片 ROM；不要复制 .hex/.hcd") : @"Linux 由 UART/USB/内核驱动处理；不要复制 .hex/.dfu/.hcd")]];

    if ([cameraTransport isEqualToString:@"facetimehd"]) {
        if (cameraData) {
            NSString *note = cameraKnown ? @"BCM1570 ISP 固件；与项目已验证的 5.60.0 同哈希" :
                                           @"BCM1570 ISP 固件；未通过项目已验证的 5.60.0 哈希校验，勿直接替换";
            [manifestRows addObject:[self manifestRow:@"camera" status:(cameraKnown ? @"yes" : @"unverified") file:@"facetimehd/firmware.bin" linuxTarget:@"facetimehd/firmware.bin" source:cameraSource sha256:cameraSHA note:note]];
        } else {
            [manifestRows addObject:[self manifestRow:@"camera" status:@"error" file:@"-" linuxTarget:@"facetimehd/firmware.bin" source:@"AppleCameraInterface.kext / KernelCollection" sha256:@"-" note:@"未能从 macOS 提取 BCM1570 摄像头固件"]];
        }
    } else {
        [manifestRows addObject:[self manifestRow:@"camera" status:@"no" file:@"-" linuxTarget:(cameraTransport ?: @"-") source:@"system_profiler / ioreg" sha256:@"-" note:([cameraTransport isEqualToString:@"uvc"] ? @"UVC 摄像头，无需 facetimehd 固件" : ([cameraTransport isEqualToString:@"none"] ? @"未检测到内置摄像头" : @"摄像头类型未识别"))]];
    }
    [manifestRows addObject:[self manifestRow:@"t2" status:@"info" file:@"-" linuxTarget:@"-" source:@"ioreg / SPiBridgeDataType" sha256:@"-" note:([machine[@"t2"] boolValue] ? @"T2 机型：Wi-Fi/BT 走 t2linux/CachyOS 的 T2 路径" : @"无 T2")]];
    for (NSString *row in manifestRows) [manifestBuffer appendString:row];

    [self notify:@"写入桌面安装包" progress:0.65];
    NSString *tempDir = [self createTemporaryDirectoryNear:finalPath error:&localError];
    if (!tempDir) {
        if (error) *error = localError;
        self.warnings = warnings;
        return nil;
    }

    BOOL writeOK = YES;
    NSError *writeError = nil;
    NSString *hardwareDir = [tempDir stringByAppendingPathComponent:@"hardware"];
    NSString *firmwareDir = [tempDir stringByAppendingPathComponent:@"firmware"];
    if (![fm createDirectoryAtPath:hardwareDir withIntermediateDirectories:YES attributes:nil error:&writeError] ||
        ![fm createDirectoryAtPath:firmwareDir withIntermediateDirectories:YES attributes:nil error:&writeError]) {
        writeOK = NO;
    }
    if (writeOK) writeOK = MBWriteString([tempDir stringByAppendingPathComponent:@"facts.json"], factsJSON, 0644, &writeError);
    if (writeOK) writeOK = MBWriteString([tempDir stringByAppendingPathComponent:@"summary.md"], summary, 0644, &writeError);
    if (writeOK) writeOK = MBWriteString([tempDir stringByAppendingPathComponent:@"README.md"], packageReadme, 0644, &writeError);
    if (writeOK) writeOK = MBWriteString([hardwareDir stringByAppendingPathComponent:@"facts.json"], factsJSON, 0644, &writeError);
    if (writeOK) writeOK = MBWriteString([hardwareDir stringByAppendingPathComponent:@"summary.md"], summary, 0644, &writeError);
    if (writeOK) writeOK = MBWriteString([firmwareDir stringByAppendingPathComponent:@"manifest.tsv"], manifestBuffer, 0644, &writeError);
    if (writeOK) writeOK = MBWriteString([firmwareDir stringByAppendingPathComponent:@"README.md"], firmwareReadme, 0644, &writeError);
    if (writeOK) writeOK = MBWriteString([firmwareDir stringByAppendingPathComponent:@"wifi-map.tsv"], wifiMap, 0644, &writeError);

    if (writeOK && isT2) {
        NSString *wifiDir = [[firmwareDir stringByAppendingPathComponent:@"macos-only"]
                             stringByAppendingPathComponent:@"share-firmware/wifi"];
        for (MBT2WifiItem *item in wifiItems) {
            NSString *out = [wifiDir stringByAppendingPathComponent:item.sourceRel];
            NSUInteger mode = [item.role isEqualToString:@"nvram"] ? 0600 : 0644;
            if (!MBWriteData(out, item.data, mode, &writeError)) {
                writeOK = NO;
                break;
            }
        }
        if (writeOK && requestedLine.length) {
            NSString *requestedPath = [[firmwareDir stringByAppendingPathComponent:@"macos-only"]
                                       stringByAppendingPathComponent:@"t2/requested-files.txt"];
            NSString *requestedText = [NSString stringWithFormat:@"%@\n", requestedLine];
            if (!MBWriteString(requestedPath, requestedText, 0644, &writeError)) writeOK = NO;
        }
    }
    if (writeOK && cameraData) {
        NSString *cameraPath = [firmwareDir stringByAppendingPathComponent:@"facetimehd/firmware.bin"];
        if (!MBWriteData(cameraPath, cameraData, 0644, &writeError)) writeOK = NO;
    }

    if (!writeOK) {
        if (error) *error = writeError ?: MBCollectorError(@"写入安装包失败");
        [self removeDirectoryQuietly:tempDir];
        self.warnings = warnings;
        return nil;
    }

    [self notify:@"生成 SHA256SUMS" progress:0.80];
    NSMutableArray *paths = [NSMutableArray array];
    NSDirectoryEnumerator *enumerator = [fm enumeratorAtPath:tempDir];
    for (NSString *relative in enumerator) {
        NSString *full = [tempDir stringByAppendingPathComponent:relative];
        BOOL isDir = NO;
        if ([fm fileExistsAtPath:full isDirectory:&isDir] && !isDir) {
            [paths addObject:relative];
        }
    }
    [paths sortUsingSelector:@selector(compare:)];
    NSMutableString *sums = [NSMutableString string];
    for (NSString *relative in paths) {
        if ([relative isEqualToString:@"SHA256SUMS"]) continue;
        NSString *full = [tempDir stringByAppendingPathComponent:relative];
        NSString *digest = MBSHA256File(full, &writeError);
        if (!digest) {
            writeOK = NO;
            break;
        }
        [sums appendFormat:@"%@  ./%@\n", digest, relative];
    }
    if (writeOK) writeOK = MBWriteString([tempDir stringByAppendingPathComponent:@"SHA256SUMS"], sums, 0644, &writeError);
    if (!writeOK) {
        if (error) *error = writeError ?: MBCollectorError(@"生成校验和失败");
        [self removeDirectoryQuietly:tempDir];
        self.warnings = warnings;
        return nil;
    }

    chmod(tempDir.fileSystemRepresentation, 0700);
    if (![fm moveItemAtPath:tempDir toPath:finalPath error:&writeError]) {
        if (error) *error = writeError;
        [self removeDirectoryQuietly:tempDir];
        self.warnings = warnings;
        return nil;
    }

    [self notify:@"创建 zip 包" progress:0.92];
    NSString *zipPath = [finalPath stringByAppendingString:@".zip"];
    NSString *ditto = MBFirstExistingExecutable(@[@"/usr/bin/ditto"]);
    if (ditto.length) {
        NSError *dittoError = nil;
        int status = 0;
        MBRunTool(ditto, @[@"-c", @"-k", @"--keepParent", finalPath, zipPath], &status, &dittoError);
        if (status != 0) {
            NSString *warning = [NSString stringWithFormat:@"zip 创建失败（ditto 退出码 %d）；目录本身仍可用", status];
            self.archiveWarning = warning;
            [warnings addObject:warning];
        } else {
            chmod(zipPath.fileSystemRepresentation, 0600);
        }
    } else {
        self.archiveWarning = @"找不到 ditto，未能创建 zip；目录本身仍可用";
        [warnings addObject:self.archiveWarning];
    }

    self.warnings = [warnings copy];
    [self notify:@"完成" progress:1.0];
    return finalPath;
}

@end
