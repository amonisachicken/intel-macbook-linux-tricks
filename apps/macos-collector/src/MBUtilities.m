#import "MBUtilities.h"
#import <CommonCrypto/CommonDigest.h>
#import <limits.h>
#import <stdlib.h>
#import <sys/stat.h>
#import <sys/sysctl.h>
#import <unistd.h>
#import <errno.h>

NSString * const MBCollectorVersion = @"1.0.3";
NSString * const MBCollectorBundleIdentifier = @"dev.macbookrevived.collector";

NSString *MBTrim(NSString *string) {
    if (!string) return @"";
    return [string stringByTrimmingCharactersInSet:
            [NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

NSString *MBRunTool(NSString *path, NSArray *arguments, int *status, NSError **error) {
    if (status) *status = -1;
    if (!path || access(path.fileSystemRepresentation, X_OK) != 0) {
        if (error) {
            *error = [NSError errorWithDomain:@"MacBookCollector"
                                         code:100
                                     userInfo:@{NSLocalizedDescriptionKey:
                                                    [NSString stringWithFormat:@"找不到可执行工具：%@", path ?: @"(nil)"]}];
        }
        return nil;
    }

    NSTask *task = [[NSTask alloc] init];
    NSPipe *pipe = [NSPipe pipe];
    [task setLaunchPath:path];
    [task setArguments:arguments ?: @[]];

    NSMutableDictionary *environment =
        [NSMutableDictionary dictionaryWithDictionary:[[NSProcessInfo processInfo] environment]];
    // Force the built-in tools to emit their stable English field names.
    environment[@"LC_ALL"] = @"C";
    environment[@"LANG"] = @"C";
    [environment removeObjectForKey:@"LANGUAGE"];
    [task setEnvironment:environment];

    [task setStandardOutput:pipe];
    [task setStandardError:pipe];
    [task setStandardInput:[NSFileHandle fileHandleWithNullDevice]];

    @try {
        [task launch];
    } @catch (NSException *exception) {
        if (error) {
            *error = [NSError errorWithDomain:@"MacBookCollector"
                                         code:101
                                     userInfo:@{NSLocalizedDescriptionKey:
                                                    [NSString stringWithFormat:@"无法启动 %@：%@", path, exception.reason ?: @"unknown"]}];
        }
        return nil;
    }

    NSData *data = [[pipe fileHandleForReading] readDataToEndOfFile];
    [task waitUntilExit];
    if (status) *status = [task terminationStatus];

    if (!data.length) return @"";
    NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!text) text = [[NSString alloc] initWithData:data encoding:NSISOLatin1StringEncoding];
    return text ?: @"";
}

NSString *MBFirstExistingExecutable(NSArray *paths) {
    for (NSString *path in paths) {
        if (path && access(path.fileSystemRepresentation, X_OK) == 0) return path;
    }
    return nil;
}

NSString *MBReadTextFile(NSString *path, NSError **error) {
    NSData *data = [NSData dataWithContentsOfFile:path options:0 error:error];
    if (!data) return nil;
    NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!text) text = [[NSString alloc] initWithData:data encoding:NSISOLatin1StringEncoding];
    return text;
}

BOOL MBWriteData(NSString *path, NSData *data, NSUInteger mode, NSError **error) {
    NSString *parent = [path stringByDeletingLastPathComponent];
    if (parent.length) {
        if (![[NSFileManager defaultManager] createDirectoryAtPath:parent
                                             withIntermediateDirectories:YES
                                                              attributes:nil
                                                                   error:error]) {
            return NO;
        }
    }
    if (![data writeToFile:path options:NSDataWritingAtomic error:error]) return NO;
    if (chmod(path.fileSystemRepresentation, (mode_t)mode) != 0) {
        if (error) {
            *error = [NSError errorWithDomain:NSPOSIXErrorDomain
                                         code:errno
                                     userInfo:@{NSLocalizedDescriptionKey:
                                                    [NSString stringWithFormat:@"无法设置权限：%@", path]}];
        }
        return NO;
    }
    return YES;
}

BOOL MBWriteString(NSString *path, NSString *string, NSUInteger mode, NSError **error) {
    return MBWriteData(path, [string dataUsingEncoding:NSUTF8StringEncoding], mode, error);
}

NSString *MBSHA256Hex(NSData *data) {
    unsigned char digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256(data.bytes, (CC_LONG)data.length, digest);
    NSMutableString *hex = [NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH * 2];
    for (NSUInteger i = 0; i < CC_SHA256_DIGEST_LENGTH; i++) {
        [hex appendFormat:@"%02x", digest[i]];
    }
    return hex;
}

NSString *MBSHA256File(NSString *path, NSError **error) {
    NSFileHandle *handle = [NSFileHandle fileHandleForReadingAtPath:path];
    if (!handle) {
        if (error) {
            *error = [NSError errorWithDomain:NSCocoaErrorDomain
                                         code:NSFileReadNoSuchFileError
                                     userInfo:@{NSLocalizedDescriptionKey:
                                                    [NSString stringWithFormat:@"无法读取文件：%@", path]}];
        }
        return nil;
    }
    CC_SHA256_CTX context;
    CC_SHA256_Init(&context);
    while (YES) {
        NSData *chunk = [handle readDataOfLength:1024 * 1024];
        if (!chunk.length) break;
        CC_SHA256_Update(&context, chunk.bytes, (CC_LONG)chunk.length);
    }
    [handle closeFile];
    unsigned char digest[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256_Final(digest, &context);
    NSMutableString *hex = [NSMutableString stringWithCapacity:CC_SHA256_DIGEST_LENGTH * 2];
    for (NSUInteger i = 0; i < CC_SHA256_DIGEST_LENGTH; i++) {
        [hex appendFormat:@"%02x", digest[i]];
    }
    return hex;
}

NSString *MBHardwareModelIdentifier(void) {
    size_t length = 0;
    if (sysctlbyname("hw.model", NULL, &length, NULL, 0) != 0 || length == 0) return nil;
    char *buffer = malloc(length + 1);
    if (!buffer) return nil;
    if (sysctlbyname("hw.model", buffer, &length, NULL, 0) != 0) {
        free(buffer);
        return nil;
    }
    buffer[length] = '\0';
    NSString *value = [NSString stringWithUTF8String:buffer];
    free(buffer);
    return MBTrim(value);
}

NSString *MBFolderTimestamp(void) {
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    [formatter setLocale:[[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"]];
    [formatter setDateFormat:@"yyyyMMdd-HHmmss"];
    [formatter setTimeZone:[NSTimeZone localTimeZone]];
    return [formatter stringFromDate:[NSDate date]];
}

NSString *MBISO8601Timestamp(void) {
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    [formatter setLocale:[[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"]];
    [formatter setDateFormat:@"yyyy-MM-dd'T'HH:mm:ssZZZZZ"];
    [formatter setTimeZone:[NSTimeZone localTimeZone]];
    return [formatter stringFromDate:[NSDate date]];
}

NSString *MBModelSlug(NSString *modelID) {
    if (!modelID) return @"unknown";
    NSMutableString *out = [NSMutableString string];
    NSString *lower = [modelID lowercaseString];
    for (NSUInteger i = 0; i < lower.length; i++) {
        unichar c = [lower characterAtIndex:i];
        if (c == ',') c = '-';
        if ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '-') {
            [out appendFormat:@"%C", c];
        } else {
            [out appendString:@"-"];
        }
    }
    NSString *slug = out;
    while ([slug rangeOfString:@"--"].location != NSNotFound) {
        slug = [slug stringByReplacingOccurrencesOfString:@"--" withString:@"-"];
    }
    slug = [slug stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"-"]];
    return slug.length ? slug : @"unknown";
}

NSString *MBValueAfterColon(NSString *text, NSString *label) {
    NSArray *values = MBValuesAfterColon(text, label);
    return values.count ? values.firstObject : nil;
}

NSArray *MBValuesAfterColon(NSString *text, NSString *label) {
    NSMutableArray *values = [NSMutableArray array];
    if (!text || !label) return values;
    NSString *prefix = [label stringByAppendingString:@":"];
    NSArray *lines = [text componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    for (NSString *raw in lines) {
        NSString *line = MBTrim(raw);
        if ([line hasPrefix:prefix]) {
            NSString *value = MBTrim([line substringFromIndex:prefix.length]);
            if (value.length) [values addObject:value];
        }
    }
    return values;
}

BOOL MBReadLE32(const uint8_t *bytes, NSUInteger length, NSUInteger offset, uint32_t *value) {
    if (!bytes || offset > length || length - offset < 4) return NO;
    if (value) {
        *value = ((uint32_t)bytes[offset]) |
                 ((uint32_t)bytes[offset + 1] << 8) |
                 ((uint32_t)bytes[offset + 2] << 16) |
                 ((uint32_t)bytes[offset + 3] << 24);
    }
    return YES;
}

BOOL MBReadLE64(const uint8_t *bytes, NSUInteger length, NSUInteger offset, uint64_t *value) {
    uint32_t low = 0, high = 0;
    if (!MBReadLE32(bytes, length, offset, &low)) return NO;
    if (!MBReadLE32(bytes, length, offset + 4, &high)) return NO;
    if (value) *value = ((uint64_t)high << 32) | low;
    return YES;
}

NSString *MBResolvePath(NSString *path) {
    if (!path) return nil;
    char *resolved = realpath(path.fileSystemRepresentation, NULL);
    if (!resolved) return nil;
    NSString *result = [NSString stringWithUTF8String:resolved];
    free(resolved);
    return result;
}

BOOL MBPathIsInside(NSString *path, NSString *directory) {
    if (!path || !directory) return NO;
    NSString *normalizedPath = [path stringByStandardizingPath];
    NSString *normalizedDir = [directory stringByStandardizingPath];
    if ([normalizedPath isEqualToString:normalizedDir]) return YES;
    if (![normalizedDir hasSuffix:@"/"]) normalizedDir = [normalizedDir stringByAppendingString:@"/"];
    return [normalizedPath hasPrefix:normalizedDir];
}

NSString *MBTSVField(NSString *string) {
    NSString *value = string ?: @"";
    value = [value stringByReplacingOccurrencesOfString:@"\t" withString:@" "];
    value = [value stringByReplacingOccurrencesOfString:@"\r" withString:@" "];
    value = [value stringByReplacingOccurrencesOfString:@"\n" withString:@" "];
    return value;
}

NSString *MBJSONString(id object, NSError **error) {
    NSData *data = [NSJSONSerialization dataWithJSONObject:object
                                                   options:NSJSONWritingPrettyPrinted
                                                     error:error];
    if (!data) return nil;
    NSString *result = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!result) return nil;
    return [result stringByAppendingString:@"\n"];
}
