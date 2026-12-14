// The Mac's own SSD wear, read through Apple's NVMe SMART user client (macOS only).
#ifndef NVMeWear_h
#define NVMeWear_h

typedef struct {
    int ok;              // 1: read; 0: could not (blocked, no NVMe disk, or the read failed)
    unsigned used;       // percent of rated life used (may pass 100)
    unsigned spare;      // percent spare blocks left
    unsigned warning;    // the drive's own critical-warning bits, 0 = none
} AMSNVMeWear;

AMSNVMeWear ams_nvme_wear(void);

#endif
