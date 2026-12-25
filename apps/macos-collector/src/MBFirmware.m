#import "MBFirmware.h"
#import "MBUtilities.h"
#import <zlib.h>
#import <limits.h>
#import <string.h>

static const NSUInteger MBMinimumCameraFirmwareSize = 500000;
static const NSUInteger MBMaximumCameraFirmwareSize = 16 * 1024 * 1024;

static NSError *MBFirmwareError(NSString *message) {
    return [NSError errorWithDomain:@"MacBookCollectorFirmware"
                                code:1
                            userInfo:@{NSLocalizedDescriptionKey: message ?: @"firmware error"}];
}

static BOOL MBReadBE32(const uint8_t *bytes, NSUInteger length, NSUInteger offset, uint32_t *value);

static BOOL MBReadBE32(const uint8_t *bytes, NSUInteger length, NSUInteger offset, uint32_t *value) {
    if (!bytes || offset > length || length - offset < 4) return NO;
    if (value) {
        *value = ((uint32_t)bytes[offset] << 24) |
                 ((uint32_t)bytes[offset + 1] << 16) |
                 ((uint32_t)bytes[offset + 2] << 8) |
                 ((uint32_t)bytes[offset + 3]);
    }
    return YES;
}

static NSData *MBDecompressGzip(NSData *input, NSError **error) {
    if (!input.length) {
        if (error) *error = MBFirmwareError(@"ISP_FIRMWARE 段为空");
        return nil;
    }
    z_stream stream;
    memset(&stream, 0, sizeof(stream));
    stream.next_in = (Bytef *)input.bytes;
    stream.avail_in = (uInt)MIN(input.length, (NSUInteger)UINT_MAX);

    // 15 window bits + 32 enables automatic gzip/zlib header detection.
    if (inflateInit2(&stream, 15 + 32) != Z_OK) {
        if (error) *error = MBFirmwareError(@"无法初始化解压器");
        return nil;
    }

    NSMutableData *output = [NSMutableData data];
    uint8_t buffer[64 * 1024];
    int result = Z_OK;
    while (result == Z_OK) {
        stream.next_out = buffer;
        stream.avail_out = sizeof(buffer);
        result = inflate(&stream, Z_NO_FLUSH);
        NSUInteger produced = sizeof(buffer) - stream.avail_out;
        if (produced) {
            [output appendBytes:buffer length:produced];
            if (output.length > MBMaximumCameraFirmwareSize) {
                result = Z_DATA_ERROR;
                break;
            }
        }
        if (result == Z_BUF_ERROR && stream.avail_in == 0) break;
    }
    inflateEnd(&stream);

    if (result != Z_STREAM_END || output.length < MBMinimumCameraFirmwareSize) {
        if (error) {
            *error = MBFirmwareError([NSString stringWithFormat:
                                      @"ISP_FIRMWARE 解压失败（zlib=%d，%lu 字节）",
                                      result, (unsigned long)output.length]);
        }
        return nil;
    }
    return output;
}

static NSData *MBExtractISPFromThinMachO(NSData *data, NSError **error) {
    const uint8_t *bytes = data.bytes;
    NSUInteger length = data.length;
    uint32_t magic = 0;
    if (!MBReadLE32(bytes, length, 0, &magic)) {
        if (error) *error = MBFirmwareError(@"Mach-O 文件过短");
        return nil;
    }

    BOOL is64 = NO;
    BOOL is32 = NO;
    if (magic == 0xfeedfacf) is64 = YES;
    else if (magic == 0xfeedface) is32 = YES;
    else {
        if (error) {
            *error = MBFirmwareError([NSString stringWithFormat:@"不支持的 Mach-O magic: 0x%08x", magic]);
        }
        return nil;
    }

    uint32_t ncmds = 0;
    if (!MBReadLE32(bytes, length, 16, &ncmds)) return nil;
    NSUInteger offset = is64 ? 32 : 28;
    NSData *lastError = nil;
    (void)lastError;

    for (uint32_t i = 0; i < ncmds; i++) {
        uint32_t cmd = 0, cmdsize = 0;
        if (!MBReadLE32(bytes, length, offset, &cmd) ||
            !MBReadLE32(bytes, length, offset + 4, &cmdsize) ||
            cmdsize < 8 ||
            offset > length ||
            length - offset < cmdsize) {
            break;
        }

        BOOL segment64 = (cmd == 0x19 && is64);
        BOOL segment32 = (cmd == 0x1 && is32);
        if (segment64 || segment32) {
            uint32_t nsects = 0;
            NSUInteger sectionOffset = 0, sectionSize = 0;
            if (segment64) {
                MBReadLE32(bytes, length, offset + 64, &nsects);
                sectionOffset = offset + 72;
                sectionSize = 80;
            } else {
                MBReadLE32(bytes, length, offset + 48, &nsects);
                sectionOffset = offset + 56;
                sectionSize = 68;
            }

            for (uint32_t s = 0; s < nsects; s++) {
                NSUInteger so = sectionOffset + (NSUInteger)s * sectionSize;
                if (so > length || length - so < sectionSize) break;
                char sectName[17];
                memset(sectName, 0, sizeof(sectName));
                memcpy(sectName, bytes + so, 16);
                if (strncmp(sectName, "ISP_FIRMWARE", 16) != 0) continue;

                uint64_t sectionFileSize = 0;
                uint32_t sectionFileOffset = 0;
                if (segment64) {
                    MBReadLE64(bytes, length, so + 40, &sectionFileSize);
                    MBReadLE32(bytes, length, so + 48, &sectionFileOffset);
                } else {
                    uint32_t size32 = 0;
                    MBReadLE32(bytes, length, so + 36, &size32);
                    sectionFileSize = size32;
                    MBReadLE32(bytes, length, so + 40, &sectionFileOffset);
                }

                if (sectionFileOffset > length ||
                    sectionFileSize == 0 ||
                    sectionFileSize > length - sectionFileOffset) {
                    continue;
                }
                NSData *compressed = [data subdataWithRange:NSMakeRange(sectionFileOffset, (NSUInteger)sectionFileSize)];
                NSData *firmware = MBDecompressGzip(compressed, error);
                if (firmware) return firmware;
            }
        }
        offset += cmdsize;
    }

    if (error && !*error) *error = MBFirmwareError(@"Mach-O 中没有可用的 ISP_FIRMWARE 段");
    return nil;
}

NSData *MBExtractISPFromMachOData(NSData *data, NSError **error) {
    const uint8_t *bytes = data.bytes;
    NSUInteger length = data.length;
    if (length < 8) {
        if (error) *error = MBFirmwareError(@"Mach-O 文件过短");
        return nil;
    }

    // FAT_MAGIC / FAT_CIGAM and FAT_MAGIC_64 / FAT_CIGAM_64.
    // The canonical on-disk apple fat header is big-endian CA FE BA BE.
    if (bytes[0] == 0xca && bytes[1] == 0xfe && bytes[2] == 0xba && bytes[3] == 0xbe) {
        uint32_t nfat = 0;
        if (!MBReadBE32(bytes, length, 4, &nfat) || nfat == 0 || nfat > 32) {
            if (error) *error = MBFirmwareError(@"通用二进制头异常");
            return nil;
        }
        for (uint32_t i = 0; i < nfat; i++) {
            NSUInteger archOffset = 8 + (NSUInteger)i * 20;
            uint32_t sliceOffset = 0, sliceSize = 0;
            if (!MBReadBE32(bytes, length, archOffset + 8, &sliceOffset) ||
                !MBReadBE32(bytes, length, archOffset + 12, &sliceSize) ||
                sliceOffset > length || sliceSize > length - sliceOffset) {
                continue;
            }
            NSData *slice = [data subdataWithRange:NSMakeRange(sliceOffset, sliceSize)];
            NSData *firmware = MBExtractISPFromThinMachO(slice, error);
            if (firmware) return firmware;
        }
    } else if (bytes[0] == 0xca && bytes[1] == 0xfe && bytes[2] == 0xba && bytes[3] == 0xbf) {
        uint32_t nfat = 0;
        if (!MBReadBE32(bytes, length, 4, &nfat) || nfat == 0 || nfat > 32) {
            if (error) *error = MBFirmwareError(@"通用二进制头异常");
            return nil;
        }
        for (uint32_t i = 0; i < nfat; i++) {
            NSUInteger archOffset = 8 + (NSUInteger)i * 32;
            uint64_t sliceOffset64 = 0, sliceSize64 = 0;
            // fat_arch_64: cputype(4), cpusubtype(4), offset(8), size(8), align(4), reserved(4)
            uint32_t offHi = 0, offLo = 0, sizeHi = 0, sizeLo = 0;
            if (!MBReadBE32(bytes, length, archOffset + 8, &offHi) ||
                !MBReadBE32(bytes, length, archOffset + 12, &offLo) ||
                !MBReadBE32(bytes, length, archOffset + 16, &sizeHi) ||
                !MBReadBE32(bytes, length, archOffset + 20, &sizeLo)) continue;
            sliceOffset64 = ((uint64_t)offHi << 32) | offLo;
            sliceSize64 = ((uint64_t)sizeHi << 32) | sizeLo;
            if (sliceOffset64 > length || sliceSize64 > length - (NSUInteger)sliceOffset64) continue;
            NSData *slice = [data subdataWithRange:NSMakeRange((NSUInteger)sliceOffset64, (NSUInteger)sliceSize64)];
            NSData *firmware = MBExtractISPFromThinMachO(slice, error);
            if (firmware) return firmware;
        }
    } else {
        // A non-fat file is a single thin Mach-O.
        return MBExtractISPFromThinMachO(data, error);
    }

    if (error && !*error) *error = MBFirmwareError(@"通用二进制中没有可解的 ISP_FIRMWARE 段");
    return nil;
}

NSData *MBExtractISPFromMachOAtOffset(NSData *container, NSUInteger offset, NSUInteger length, NSError **error) {
    if (!container || offset > container.length || length > container.length - offset) {
        if (error) *error = MBFirmwareError(@"Mach-O 切片越界");
        return nil;
    }
    NSData *slice = [container subdataWithRange:NSMakeRange(offset, length)];
    return MBExtractISPFromThinMachO(slice, error);
}

NSData *MBExtractISPFromBinaryPath(NSString *binaryPath, NSError **error) {
    NSData *data = [NSData dataWithContentsOfFile:binaryPath options:0 error:error];
    if (!data) return nil;
    return MBExtractISPFromMachOData(data, error);
}

NSData *MBExtractISPFirmwareFromFile(NSString *path, NSError **error) {
    return MBExtractISPFromBinaryPath(path, error);
}

static BOOL MBParseNumbersAfter(NSString *line, NSString *sizeToken, NSString *offsetToken,
                                NSUInteger *size, NSUInteger *offset) {
    NSArray *tokens = [line componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    BOOL gotSize = NO, gotOffset = NO;
    for (NSString *token in tokens) {
        if ([token hasPrefix:sizeToken]) {
            long long value = [[token substringFromIndex:sizeToken.length] longLongValue];
            if (value > 0) {
                *size = (NSUInteger)value;
                gotSize = YES;
            }
        } else if ([token hasPrefix:offsetToken]) {
            long long value = [[token substringFromIndex:offsetToken.length] longLongValue];
            if (value >= 0) {
                *offset = (NSUInteger)value;
                gotOffset = YES;
            }
        }
    }
    return gotSize && gotOffset;
}

NSData *MBExtractISPFromCurrentSystem(NSString **sourceDescription, NSError **error) {
    NSString *kmutil = MBFirstExistingExecutable(@[@"/usr/bin/kmutil"]);
    if (!kmutil) {
        if (error) *error = MBFirmwareError(@"本机没有 kmutil（仅 macOS 11+ 提供）");
        return nil;
    }

    NSError *runError = nil;
    NSString *output = MBRunTool(kmutil,
        @[@"inspect", @"-b", @"com.apple.driver.AppleCameraInterface", @"--show-fileset-entries"],
        NULL, &runError);
    if (!output.length) {
        if (error) *error = runError ?: MBFirmwareError(@"kmutil 没有返回内容");
        return nil;
    }

    NSString *currentKC = nil;
    BOOL inCamera = NO;
    NSUInteger sectionSize = 0, sectionOffset = 0;
    for (NSString *rawLine in [output componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
        NSString *line = rawLine;

        NSRange atRange = [line rangeOfString:@" at /"];
        NSRange kcRange = [line rangeOfString:@".kc"];
        if (atRange.location != NSNotFound && kcRange.location != NSNotFound && kcRange.location > atRange.location) {
            NSUInteger start = atRange.location + 4; // skip " at "
            NSUInteger end = kcRange.location + kcRange.length;
            currentKC = [line substringWithRange:NSMakeRange(start, end - start)];
            inCamera = NO;
        }

        if ([line rangeOfString:@"LC_FILESET_ENTRY"].location != NSNotFound) {
            inCamera = ([line rangeOfString:@"entry:com.apple.driver.AppleCameraInterface"].location != NSNotFound);
            continue;
        }

        if (inCamera &&
            [line rangeOfString:@"sectname '__DATA,ISP_FIRMWARE'"].location != NSNotFound &&
            currentKC.length) {
            if (MBParseNumbersAfter(line, @"size:", @"offset:", &sectionSize, &sectionOffset)) break;
        }
    }

    if (!currentKC.length || !sectionSize) {
        if (error) *error = MBFirmwareError(@"kmutil 输出中没有 AppleCameraInterface 的 ISP_FIRMWARE 段");
        return nil;
    }


    NSFileHandle *handle = [NSFileHandle fileHandleForReadingAtPath:currentKC];
    if (!handle) {
        if (error) *error = MBFirmwareError([NSString stringWithFormat:@"无法打开内核集合：%@", currentKC]);
        return nil;
    }
    @try {
        [handle seekToFileOffset:(unsigned long long)sectionOffset];
    } @catch (NSException *exception) {
        [handle closeFile];
        if (error) *error = MBFirmwareError(@"无法定位内核集合中的摄像头固件段");
        return nil;
    }
    NSData *compressed = [handle readDataOfLength:sectionSize];
    [handle closeFile];
    if (compressed.length != sectionSize) {
        if (error) *error = MBFirmwareError(@"读取内核集合中的摄像头固件段失败");
        return nil;
    }

    NSData *firmware = MBDecompressGzip(compressed, error);
    if (!firmware) return nil;
    if (sourceDescription) {
        *sourceDescription = [NSString stringWithFormat:@"%@ 内 AppleCameraInterface __DATA,ISP_FIRMWARE 段（kmutil）", currentKC];
    }
    return firmware;
}

NSData *MBExtractCameraFirmware(NSString **sourceDescription, NSError **error) {
    NSString *kextDir = @"/System/Library/Extensions/AppleCameraInterface.kext";
    NSString *resourceFirmware = [kextDir stringByAppendingPathComponent:@"Contents/Resources/firmware.bin"];
    if ([[NSFileManager defaultManager] fileExistsAtPath:resourceFirmware]) {
        NSData *data = [NSData dataWithContentsOfFile:resourceFirmware options:0 error:error];
        if (data.length >= MBMinimumCameraFirmwareSize) {
            if (sourceDescription) *sourceDescription = resourceFirmware;
            return data;
        }
    }

    NSString *binary = [kextDir stringByAppendingPathComponent:@"Contents/MacOS/AppleCameraInterface"];
    if ([[NSFileManager defaultManager] fileExistsAtPath:binary]) {
        NSError *binaryError = nil;
        NSData *data = MBExtractISPFromBinaryPath(binary, &binaryError);
        if (data) {
            if (sourceDescription) *sourceDescription = [binary stringByAppendingString:@" 的 __DATA,ISP_FIRMWARE 段"];
            return data;
        }
    }

    NSError *kcError = nil;
    NSString *kcSource = nil;
    NSData *data = MBExtractISPFromCurrentSystem(&kcSource, &kcError);
    if (data) {
        if (sourceDescription) *sourceDescription = kcSource;
        return data;
    }

    if (error) {
        *error = kcError ?: MBFirmwareError(@"未能从 kext 或系统内核集合中提取摄像头固件");
    }
    return nil;
}
