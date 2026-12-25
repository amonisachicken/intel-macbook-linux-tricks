#import <Foundation/Foundation.h>

typedef void (^MBProgressBlock)(NSString *message, double progress);

/// Offline, read-only collector. It never asks for privileges, modifies the
/// system, or stores the device serial number.
@interface MBCollector : NSObject

@property (nonatomic, copy) MBProgressBlock progress;
@property (nonatomic, readonly, copy) NSArray *warnings;
/// Non-fatal archive warning (for example, if ditto could not create the zip).
@property (nonatomic, readonly, copy) NSString *archiveWarning;

/// Collect into <parent>/MacBook-<slug>-<timestamp> and create a zip.
/// If exactPath is non-nil, use that exact directory instead (must not exist).
/// Returns the final directory path, or nil with an error.
- (NSString *)collectIntoParent:(NSString *)parent
                      exactPath:(NSString *)exactPath
                           error:(NSError **)error;

@end
