#import "MBT2Wifi.h"
#import "MBUtilities.h"
#import <string.h>

@interface MBT2WifiItem ()
@end

@implementation MBT2WifiItem
@end

static NSError *MBT2Error(NSString *message) {
    return [NSError errorWithDomain:@"MacBookCollectorT2"
                                code:1
                            userInfo:@{NSLocalizedDescriptionKey: message ?: @"T2 Wi-Fi error"}];
}

NSString *MBFindRequestedFilesLine(NSString *ioregText) {
    if (!ioregText.length) return nil;
    for (NSString *raw in [ioregText componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
        if ([raw rangeOfString:@"RequestedFiles"].location != NSNotFound &&
            [raw rangeOfString:@"Firmware"].location != NSNotFound) {
            NSRange requestRange = [raw rangeOfString:@"\"RequestedFiles\""];
            if (requestRange.location == NSNotFound) requestRange = [raw rangeOfString:@"RequestedFiles"];
            NSString *line = MBTrim(requestRange.location == NSNotFound ? raw : [raw substringFromIndex:requestRange.location]);
            if (line.length) return line;
        }
    }
    return nil;
}

NSDictionary *MBParseRequestedFilesLine(NSString *line) {
    NSMutableDictionary *result = [NSMutableDictionary dictionary];
    if (!line.length) return result;
    NSRange requestedRange = [line rangeOfString:@"RequestedFiles"];
    if (requestedRange.location == NSNotFound) return result;
    NSString *segment = [line substringFromIndex:requestedRange.location];
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:
                                  @"\"([^\"]+)\"\\s*=\\s*\"([^\"]+)\""
                                                                          options:0
                                                                            error:nil];
    NSArray *matches = [regex matchesInString:segment options:0 range:NSMakeRange(0, segment.length)];
    for (NSTextCheckingResult *match in matches) {
        if (match.numberOfRanges < 3) continue;
        NSString *key = [segment substringWithRange:[match rangeAtIndex:1]];
        NSString *value = [segment substringWithRange:[match rangeAtIndex:2]];
        if (![key isEqualToString:@"RequestedFiles"] && value.length) {
            result[key] = value;
        }
    }
    return result;
}

static NSString *MBStringByRemovingAppleSuffix(NSString *stem) {
    NSMutableArray *parts = [NSMutableArray arrayWithArray:[stem componentsSeparatedByString:@"-"]];
    while (parts.count > 1) {
        NSString *last = parts.lastObject;
        BOOL variant = NO;
        if ([last isEqualToString:@"ID"]) {
            variant = YES;
        } else if (last.length > 1 && [last hasPrefix:@"X"]) {
            NSString *digits = [last substringFromIndex:1];
            NSCharacterSet *nonDigits = [[NSCharacterSet decimalDigitCharacterSet] invertedSet];
            variant = (digits.length > 0 && [digits rangeOfCharacterFromSet:nonDigits].location == NSNotFound);
        }
        if (!variant) break;
        [parts removeLastObject];
    }
    return [parts componentsJoinedByString:@"-"];
}

static NSString *MBRelativePath(NSString *path, NSString *root) {
    NSString *resolvedPath = MBResolvePath(path);
    NSString *resolvedRoot = MBResolvePath(root);
    if (!resolvedPath || !resolvedRoot) return nil;
    if ([resolvedPath isEqualToString:resolvedRoot]) return @"";
    NSString *prefix = [resolvedRoot hasSuffix:@"/"] ? resolvedRoot : [resolvedRoot stringByAppendingString:@"/"];
    if (![resolvedPath hasPrefix:prefix]) return nil;
    return [resolvedPath substringFromIndex:prefix.length];
}

static NSString *MBSHA256ForPath(NSString *path, NSMutableDictionary *cache, NSError **error) {
    NSString *cached = cache[path];
    if (cached) return cached;
    NSString *digest = MBSHA256File(path, error);
    if (digest) cache[path] = digest;
    return digest;
}

static BOOL MBGroupHasSingleContent(NSString *directory, NSString *prefix, NSMutableDictionary *hashCache,
                                    NSError **error) {
    NSArray *names = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:directory error:error];
    if (!names) return NO;
    NSMutableSet *hashes = [NSMutableSet set];
    NSString *first = nil;
    for (NSString *name in names) {
        if (![name hasPrefix:prefix] || ![name hasSuffix:@".txt"]) continue;
        if ([name rangeOfString:@"-X"].location != NSNotFound) continue;
        NSString *path = [directory stringByAppendingPathComponent:name];
        NSError *hashError = nil;
        NSString *digest = MBSHA256ForPath(path, hashCache, &hashError);
        if (!digest) continue;
        [hashes addObject:digest];
        if (!first) first = digest;
        if (hashes.count > 1) return NO;
    }
    return first != nil;
}

static NSDictionary *MBParseNvramName(NSString *name) {
    NSString *base = [name stringByDeletingPathExtension];
    NSArray *tokens = [base componentsSeparatedByString:@"_"];
    NSMutableDictionary *result = [NSMutableDictionary dictionary];
    for (NSString *token in tokens) {
        if (!token.length) continue;
        if ([token hasPrefix:@"P-"]) {
            NSString *platform = [token substringFromIndex:2];
            NSRange dash = [platform rangeOfString:@"-"];
            if (dash.location != NSNotFound) platform = [platform substringToIndex:dash.location];
            result[@"P"] = platform;
        } else if ([token hasPrefix:@"M-"]) {
            result[@"M"] = [token substringFromIndex:2];
        } else if ([token hasPrefix:@"V-"]) {
            result[@"V"] = [token substringFromIndex:2];
        } else if ([token hasPrefix:@"m-"]) {
            result[@"m"] = [token substringFromIndex:2];
        }
    }
    return result;
}

static NSString *MBFallbackNvramSuffix(NSString *canonicalName) {
    NSString *base = [canonicalName stringByDeletingPathExtension];
    if ([base hasPrefix:@"P-"]) base = [base substringFromIndex:2];
    NSString *result = base;
    result = [result stringByReplacingOccurrencesOfString:@"_M-" withString:@"-"];
    result = [result stringByReplacingOccurrencesOfString:@"_V-" withString:@"-"];
    result = [result stringByReplacingOccurrencesOfString:@"__m-" withString:@"-"];
    NSRange variantRange = [result rangeOfString:@"-X"];
    if (variantRange.location != NSNotFound) {
        result = [result substringToIndex:variantRange.location];
    }
    return result;
}

NSString *MBT2NvramLinuxName(NSString *wifiRoot, NSString *chipDir,
                             NSString *canonicalNvramName, NSError **error) {
    if (!wifiRoot.length || !chipDir.length || !canonicalNvramName.length) {
        if (error) *error = MBT2Error(@"NVRAM 名称解析参数不完整");
        return nil;
    }
    NSString *directory = [wifiRoot stringByAppendingPathComponent:chipDir];
    NSDictionary *props = MBParseNvramName(canonicalNvramName);
    NSString *platform = props[@"P"], *board = props[@"M"], *vendor = props[@"V"], *version = props[@"m"];
    if (!platform.length || !board.length || !vendor.length || !version.length) {
        if (error) *error = MBT2Error(@"无法解析板级 NVRAM 文件名");
        return nil;
    }

    NSMutableDictionary *hashCache = [NSMutableDictionary dictionary];
    NSError *groupError = nil;

    NSString *mPrefix = [NSString stringWithFormat:@"P-%@_M-%@_V-%@__m-", platform, board, vendor];
    if (!MBGroupHasSingleContent(directory, mPrefix, hashCache, &groupError)) {
        return [NSString stringWithFormat:@"%@-%@-%@-%@", platform, board, vendor, version];
    }

    NSString *vPrefix = [NSString stringWithFormat:@"P-%@_M-%@_V-", platform, board];
    if (!MBGroupHasSingleContent(directory, vPrefix, hashCache, &groupError)) {
        return [NSString stringWithFormat:@"%@-%@-%@", platform, board, vendor];
    }

    NSString *mBoardPrefix = [NSString stringWithFormat:@"P-%@_M-", platform];
    if (!MBGroupHasSingleContent(directory, mBoardPrefix, hashCache, &groupError)) {
        return [NSString stringWithFormat:@"%@-%@", platform, board];
    }

    return platform;
}

static NSString *MBLinuxNameFromBase(NSString *base, NSString *ext, NSString *chipRev) {
    return [NSString stringWithFormat:@"brcmfmac%@-pcie.apple,%@.%@", chipRev, base, ext];
}

NSArray *MBT2WifiPlan(NSString *wifiRoot, NSDictionary *requested,
                      NSArray **warnings, NSError **error) {
    NSMutableArray *items = [NSMutableArray array];
    NSMutableArray *localWarnings = [NSMutableArray array];
    if (warnings) *warnings = localWarnings;

    if (!wifiRoot.length || !requested.count) {
        if (error) *error = MBT2Error(@"缺少 /usr/share/firmware/wifi 或 RequestedFiles");
        return nil;
    }
    if (![[NSFileManager defaultManager] fileExistsAtPath:wifiRoot isDirectory:NULL]) {
        if (error) *error = MBT2Error([NSString stringWithFormat:@"缺少 Wi-Fi 固件目录：%@", wifiRoot]);
        return nil;
    }

    NSArray *order = @[
        @[@"Firmware", @"firmware", @"wifi-firmware", @"bin", @"T2 Wi-Fi 固件（Apple 变体）"],
        @[@"Regulatory", @"regulatory", @"wifi-clm", @"clm_blob", @"CLM 监管域"],
        @[@"TxCap", @"txcap", @"wifi-txcap", @"txcap_blob", @"TxCap 校准"],
        @[@"NVRAM", @"nvram", @"wifi-nvram", @"txt", @"板级 NVRAM（含本机 MAC，勿公开）"]
    ];

    NSMutableSet *seenKeys = [NSMutableSet set];
    for (NSArray *spec in order) {
        NSString *key = spec[0];
        [seenKeys addObject:key];
        NSString *requestedRel = requested[key];
        if (!requestedRel.length) {
            [localWarnings addObject:[NSString stringWithFormat:@"RequestedFiles 缺少 %@", key]];
            continue;
        }

        NSString *requestedAbs = [wifiRoot stringByAppendingPathComponent:requestedRel];
        NSString *resolvedAbs = MBResolvePath(requestedAbs);
        if (!resolvedAbs || ![[NSFileManager defaultManager] fileExistsAtPath:resolvedAbs]) {
            [localWarnings addObject:[NSString stringWithFormat:@"T2 Wi-Fi 请求文件缺失：%@", requestedRel]];
            continue;
        }
        if (!MBPathIsInside(requestedAbs, wifiRoot) || !MBPathIsInside(resolvedAbs, wifiRoot)) {
            [localWarnings addObject:[NSString stringWithFormat:@"忽略越界的 RequestedFiles 路径：%@", requestedRel]];
            continue;
        }

        NSData *data = [NSData dataWithContentsOfFile:requestedAbs options:0 error:error];
        if (!data.length) {
            [localWarnings addObject:[NSString stringWithFormat:@"无法读取 T2 Wi-Fi 文件：%@", requestedRel]];
            continue;
        }

        NSArray *components = [requestedRel componentsSeparatedByString:@"/"];
        if (components.count < 2) {
            [localWarnings addObject:[NSString stringWithFormat:@"无法识别 T2 Wi-Fi 路径：%@", requestedRel]];
            continue;
        }
        NSString *chipDir = components.firstObject;
        NSRange sRange = [chipDir rangeOfString:@"__s-"];
        if (![chipDir hasPrefix:@"C-"] || sRange.location == NSNotFound) {
            [localWarnings addObject:[NSString stringWithFormat:@"无法识别 T2 Wi-Fi 芯片目录：%@", chipDir]];
            continue;
        }
        NSString *chip = [chipDir substringWithRange:NSMakeRange(2, sRange.location - 2)];
        NSString *rev = [[chipDir substringFromIndex:sRange.location + 4] lowercaseString];
        NSString *chipRev = [[chip stringByAppendingString:rev] lowercaseString];

        NSString *role = spec[1];
        NSString *sourceRel = requestedRel;
        NSString *linuxBase = nil;
        NSString *linuxExt = spec[3];

        if ([role isEqualToString:@"firmware"]) {
            linuxBase = MBStringByRemovingAppleSuffix([[requestedRel lastPathComponent] stringByDeletingPathExtension]);
        } else if ([role isEqualToString:@"regulatory"] || [role isEqualToString:@"txcap"]) {
            NSString *relative = MBRelativePath(resolvedAbs, wifiRoot);
            if (relative.length) sourceRel = relative;
            linuxBase = MBStringByRemovingAppleSuffix([[sourceRel lastPathComponent] stringByDeletingPathExtension]);
        } else {
            NSString *relative = MBRelativePath(resolvedAbs, wifiRoot);
            if (relative.length) sourceRel = relative;
            NSString *canonicalName = [resolvedAbs lastPathComponent];
            NSString *suffix = MBT2NvramLinuxName(wifiRoot, chipDir, canonicalName, NULL);
            if (!suffix.length) {
                suffix = MBFallbackNvramSuffix(canonicalName);
                [localWarnings addObject:[NSString stringWithFormat:@"NVRAM 名称未能完全折叠：%@", canonicalName]];
            }
            linuxBase = suffix;
        }

        if (!linuxBase.length) {
            [localWarnings addObject:[NSString stringWithFormat:@"无法生成 Linux 文件名：%@", requestedRel]];
            continue;
        }

        MBT2WifiItem *item = [[MBT2WifiItem alloc] init];
        item.requestKey = key;
        item.role = role;
        item.component = spec[2];
        item.requestedRel = requestedRel;
        item.sourceRel = sourceRel;
        item.linuxName = MBLinuxNameFromBase(linuxBase, linuxExt, chipRev);
        item.note = spec[4];
        item.data = data;
        item.sha256 = MBSHA256Hex(data);
        [items addObject:item];
    }

    for (NSString *key in requested.allKeys) {
        if (![seenKeys containsObject:key]) {
            [localWarnings addObject:[NSString stringWithFormat:@"未识别的 RequestedFiles 项：%@", key]];
        }
    }
    return items;
}
