#import <Foundation/Foundation.h>

FOUNDATION_EXPORT NSString * const MBCollectorVersion;
FOUNDATION_EXPORT NSString * const MBCollectorBundleIdentifier;

/// Trim leading/trailing whitespace and newlines.
NSString *MBTrim(NSString *string);

/// Run an executable directly (no shell). Standard error is merged into the
/// returned text. Returns nil and fills status/error when the process cannot
/// be launched.
NSString *MBRunTool(NSString *path, NSArray *arguments, int *status, NSError **error);

/// Return the first existing executable among the candidates.
NSString *MBFirstExistingExecutable(NSArray *paths);

/// Read a UTF-8 text file. Returns nil on failure.
NSString *MBReadTextFile(NSString *path, NSError **error);

/// Write data atomically with explicit permissions. Parent directories are
/// created when missing.
BOOL MBWriteData(NSString *path, NSData *data, NSUInteger mode, NSError **error);
BOOL MBWriteString(NSString *path, NSString *string, NSUInteger mode, NSError **error);

/// SHA-256 helpers (CommonCrypto; no external command).
NSString *MBSHA256Hex(NSData *data);
NSString *MBSHA256File(NSString *path, NSError **error);

/// Current hardware model from sysctl (hw.model), or nil.
NSString *MBHardwareModelIdentifier(void);

/// Timestamp helpers. Folder timestamps are local time.
NSString *MBFolderTimestamp(void);
NSString *MBISO8601Timestamp(void);

/// MacBookPro14,1 -> macbookpro14-1.
NSString *MBModelSlug(NSString *modelID);

/// Simple line parsing used for system_profiler output.
NSString *MBValueAfterColon(NSString *text, NSString *label);
NSArray *MBValuesAfterColon(NSString *text, NSString *label);

/// Read a little-endian value from bytes with bounds checks.
BOOL MBReadLE32(const uint8_t *bytes, NSUInteger length, NSUInteger offset, uint32_t *value);
BOOL MBReadLE64(const uint8_t *bytes, NSUInteger length, NSUInteger offset, uint64_t *value);

/// Resolve all symlinks, returning a canonical absolute path.
NSString *MBResolvePath(NSString *path);

/// True when path is inside (or equal to) directory. Both should be absolute.
BOOL MBPathIsInside(NSString *path, NSString *directory);

/// Sanitize a string for use as a single TSV field.
NSString *MBTSVField(NSString *string);

/// Build a JSON object string with sorted keys. Returns nil on failure.
NSString *MBJSONString(id object, NSError **error);
