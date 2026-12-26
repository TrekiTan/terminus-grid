#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Runs the RemoteCall overlay demo against SpringBoard.
/// stage 0 = finding SpringBoard, 1 = session established (calls starting).
/// Returns 0 on success.
int rc_run(void (^ _Nullable progress)(NSInteger stage));

/// Changes the Home Screen icon grid to rows x columns via SpringBoard's
/// SBHIconManager (RemoteCall).  Returns 0 when the readback matches.
int rc_icongrid_apply(uint32_t rows, uint32_t cols,
                      void (^ _Nullable log)(NSString *line));

NS_ASSUME_NONNULL_END
