//
//  icongrid.m
//  Demo
//
//  Home Screen icon grid tool for iPhone 14 Pro on iOS 27.0.1 (24A446).
//
//  Flow (background queue, like RemoteCallRun):
//    1. krw_init()            -- KASLR slide + the ANE kernel read/write
//                                primitive (iPhone15,2/24A446 profile).
//    2. RCBulkSessionAdmit + RCBulkSessionBegin
//    3. if allproc is not known for this build: scan kernel __DATA through
//       the bulk read session for the process list head (rc_compat_scan_allproc)
//    4. rc_icongrid_apply(rows, cols) -- RemoteCall into SpringBoard and
//       set the SBHIconManager row/column counts
//    5. RCBulkSessionEnd
//
//  The result callback runs on the main queue.
//

#import "bridging_header.h"
#import "bulk_session_lease.h"
#import "demo_target.h"
#import "krw.h"
#import "rc_compat.h"
#import "remotecall.h"

void IconGridRun(uint32_t rows, uint32_t cols,
                 void (^phase)(DemoPhase),
                 void (^message)(NSString *line))
{
    void (^report)(DemoPhase) = [phase copy];
    void (^log)(NSString *) = [message copy];

    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSString *machine = nil, *build = nil;
        RCDemoTarget target = RCDemoCurrentTarget(&machine, &build);
        // The grid tool requires the iPhone15,2 / 24A446 profile.  Other
        // targets have their own profiles in the KRW engine but the icon-grid
        // RemoteCall path here is only wired for this one.
        BOOL supported = target == RCDemoTargetIphone15_2_24A446;
        if (!supported) {
            log([NSString stringWithFormat:
                @"IconGrid: unsupported target %@/%@ (needs iPhone15,2 24A446)",
                machine, build]);
            report(DemoPhaseFailed);
            return;
        }

        report(DemoPhaseKASLR);
        int status = krw_init(^(NSString *line) {
            if (log) log(line);
            if ([line containsString:@"KASLR RESOLVED"] ||
                [line containsString:@"KASLR CACHE HIT"]) {
                if (report) report(DemoPhaseExploit);
            }
        });
        if (status != KRWStatusOK) {
            log([NSString stringWithFormat:@"IconGrid: krw_init failed: %@",
                krw_last_error()]);
            report(DemoPhaseFailed);
            return;
        }
        KRWInfo info = krw_info();
        log([NSString stringWithFormat:
            @"IconGrid: KRW ready slide=%#llx base=%#llx",
            info.kernelSlide, info.kernelBase]);

        // x1 structure layout for iPhone15,2 / 24A446.
        rc_compat_apply_iphone15_2();

        NSString *error = nil;
        if (!RCBulkSessionAdmit(&error)) {
            log([NSString stringWithFormat:@"IconGrid: %@", error]);
            report(DemoPhaseFailed);
            return;
        }
        if (!RCBulkSessionBegin(&error)) {
            log([NSString stringWithFormat:@"IconGrid: bulk begin: %@", error]);
            report(DemoPhaseFailed);
            return;
        }

        uint64_t allproc = rc_detected_allproc;
        if (!allproc) {
            report(DemoPhaseFind);
            allproc = rc_compat_scan_allproc(info.kernelSlide, ^(NSString *line) {
                log(line);
            });
        }
        if (!allproc) {
            log(@"IconGrid: allproc not found; cannot reach SpringBoard");
            NSString *endError = nil;
            if (!RCBulkSessionEnd(&endError)) {
                log([NSString stringWithFormat:@"IconGrid: bulk end: %@", endError]);
            }
            report(DemoPhaseFailed);
            return;
        }
        log([NSString stringWithFormat:@"IconGrid: allproc static=%#llx", allproc]);

        rc_detected_allproc = allproc;
        rc_compat_apply_iphone15_2();

        report(DemoPhaseRemoteCall);
        int rc = rc_icongrid_apply(rows, cols, ^(NSString *line) {
            if (log) log(line);
        });

        NSString *endError = nil;
        if (!RCBulkSessionEnd(&endError)) {
            log([NSString stringWithFormat:@"IconGrid: bulk end: %@", endError]);
            report(DemoPhaseFailed);
            return;
        }

        report(rc == 0 ? DemoPhaseDone : DemoPhaseFailed);
    });
}
