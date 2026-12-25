#import <Foundation/Foundation.h>

/// One firmware file selected for a T2 Mac.
@interface MBT2WifiItem : NSObject
@property (nonatomic, copy) NSString *requestKey;       // Firmware, Regulatory, TxCap, NVRAM
@property (nonatomic, copy) NSString *role;             // firmware, regulatory, txcap, nvram
@property (nonatomic, copy) NSString *component;        // firmware manifest component
@property (nonatomic, copy) NSString *requestedRel;     // C-.../P-...-X2_... (as requested by ioreg)
@property (nonatomic, copy) NSString *sourceRel;        // stored path relative to wifi root
@property (nonatomic, copy) NSString *linuxName;        // brcmfmac... name for Linux
@property (nonatomic, copy) NSString *note;
@property (nonatomic, strong) NSData *data;
@property (nonatomic, copy) NSString *sha256;
@end

/// Parse the value of ioreg's RequestedFiles property, for example:
/// RequestedFiles = ({"Firmware"="C-4355__s-C1/hawaii.trx", ...})
/// Returns a dictionary keyed by Firmware/TxCap/Regulatory/NVRAM.
NSDictionary *MBParseRequestedFilesLine(NSString *line);

/// Find the first RequestedFiles line in an ioreg dump.
NSString *MBFindRequestedFilesLine(NSString *ioregText);

/// Build the minimal T2 Wi-Fi plan. Only files explicitly requested by the
/// chip are returned. The Linux names follow the t2linux firmware.sh rules,
/// including its content-based collapsing of identical NVRAM variants.
/// On failure returns nil and fills error. Partial results can be returned
/// through items plus warnings (e.g. one requested file missing).
NSArray *MBT2WifiPlan(NSString *wifiRoot, NSDictionary *requested,
                      NSArray **warnings, NSError **error);

/// Exposed for tests: convert a canonical NVRAM filename into a Linux suffix.
NSString *MBT2NvramLinuxName(NSString *wifiRoot, NSString *chipDir,
                             NSString *canonicalNvramName, NSError **error);
