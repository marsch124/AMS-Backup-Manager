// The Mac's own SSD wear, read through Apple's NVMe SMART user client. Reads only; never crashes when blocked.
#include <TargetConditionals.h>
#if TARGET_OS_OSX
#include <string.h>
#include <IOKit/IOKitLib.h>
#include <IOKit/IOCFPlugIn.h>
#include <IOKit/storage/nvme/NVMeSMARTLibExternal.h>
#include "NVMeWear.h"

AMSNVMeWear ams_nvme_wear(void) {
    AMSNVMeWear out = {0, 0, 0, 0};
    io_iterator_t it = 0;
    if (IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IONVMeBlockStorageDevice"), &it) != KERN_SUCCESS) return out;
    io_service_t s;
    while (!out.ok && (s = IOIteratorNext(it))) {
        // Only the Mac's own disk: an NVMe backup disk on Thunderbolt or USB says "External" and is skipped.
        CFTypeRef pc = IORegistryEntryCreateCFProperty(s, CFSTR("Protocol Characteristics"), kCFAllocatorDefault, 0);
        int external = 0;
        if (pc) {
            if (CFGetTypeID(pc) == CFDictionaryGetTypeID()) {
                CFTypeRef loc = CFDictionaryGetValue((CFDictionaryRef)pc, CFSTR("Physical Interconnect Location"));
                if (loc && CFGetTypeID(loc) == CFStringGetTypeID() &&
                    CFStringCompare((CFStringRef)loc, CFSTR("Internal"), kCFCompareCaseInsensitive) != kCFCompareEqualTo) external = 1;
            }
            CFRelease(pc);
        }
        if (external) { IOObjectRelease(s); continue; }
        IOCFPlugInInterface **plug = NULL;
        SInt32 score = 0;
        if (IOCreatePlugInInterfaceForService(s, kIONVMeSMARTUserClientTypeID, kIOCFPlugInInterfaceID, &plug, &score) == KERN_SUCCESS && plug) {
            IONVMeSMARTInterface **smart = NULL;
            if ((*plug)->QueryInterface(plug, CFUUIDGetUUIDBytes(kIONVMeSMARTInterfaceID), (LPVOID *)&smart) == S_OK && smart) {
                NVMeSMARTData d;
                memset(&d, 0, sizeof(d));
                if ((*smart)->SMARTReadData(smart, &d) == KERN_SUCCESS) {
                    out.ok = 1; out.used = d.PERCENTAGE_USED; out.spare = d.AVAILABLE_SPARE; out.warning = d.CRITICAL_WARNING;
                }
                (*smart)->Release(smart);
            }
            IODestroyPlugInInterface(plug);
        }
        IOObjectRelease(s);
    }
    IOObjectRelease(it);
    return out;
}
#endif
