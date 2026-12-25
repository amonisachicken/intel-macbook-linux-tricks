#import <Foundation/Foundation.h>

/// Camera ISP firmware found in AppleCameraInterface. The original BCM1570
/// firmware is a gzip stream stored in a Mach-O section named ISP_FIRMWARE.
/// The returned data is the decompressed firmware (typically 1,417,220 bytes).

/// Extract ISP_FIRMWARE from the bytes of a thin or universal Mach-O.
NSData *MBExtractISPFromMachOData(NSData *data, NSError **error);

/// Read an AppleCameraInterface binary (Mach-O) and extract its ISP firmware.
NSData *MBExtractISPFromBinaryPath(NSString *binaryPath, NSError **error);

/// Ask the OS (kmutil) to locate the section inside a kernel collection.
/// This is the no-Python fallback for macOS 11+ where the kext itself is a
/// shell and the real binary lives in SystemKernelExtensions.kc.
NSData *MBExtractISPFromCurrentSystem(NSString **sourceDescription, NSError **error);

/// Try, in order: a loose firmware.bin, the kext binary's ISP_FIRMWARE
/// section, and the kernel collection through kmutil.
NSData *MBExtractCameraFirmware(NSString **sourceDescription, NSError **error);

/// Query discovery of the camera kext without extracting (used by tests).
NSData *MBExtractISPFirmwareFromFile(NSString *path, NSError **error);

/// Internal helper exposed for the test harness: find and decompress the
/// first ISP_FIRMWARE section in a Mach-O at a known file offset.
NSData *MBExtractISPFromMachOAtOffset(NSData *container, NSUInteger offset, NSUInteger length, NSError **error);
