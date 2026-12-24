// Shakes a Google Stadia Controller on macOS, over USB or Bluetooth.
// Reads lines of "strong weak milliseconds" (0-65535) from standard input; stops with the game.
// Build: clang -O2 -arch arm64 -arch x86_64 -framework IOKit -framework CoreFoundation -o tools/padbuzz tools/padbuzz.c
#include <IOKit/hid/IOHIDManager.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static IOHIDManagerRef hid;
static CFAbsoluteTime until = 0;
static int shaking = 0;

static int force(int strong, int weak) {
	int sent = 0;
	uint8_t r[5] = {0x05, strong & 0xff, strong >> 8, weak & 0xff, weak >> 8};
	CFSetRef set = IOHIDManagerCopyDevices(hid);
	if (!set) return 0;
	CFIndex n = CFSetGetCount(set);
	const void **d = malloc(sizeof(void *) * n);
	CFSetGetValues(set, d);
	for (CFIndex i = 0; i < n; i++) {
		IOReturn e = IOHIDDeviceSetReport((IOHIDDeviceRef)d[i], kIOHIDReportTypeOutput, 0x05, r, sizeof r);
		if (e == kIOReturnSuccess) sent++;
		else fprintf(stderr, "padbuzz: report refused 0x%x\n", e);
	}
	free(d);
	CFRelease(set);
	return sent;
}

int main(void) {
	hid = IOHIDManagerCreate(kCFAllocatorDefault, kIOHIDOptionsTypeNone);
	int vendor = 0x18d1, product = 0x9400;
	CFNumberRef v = CFNumberCreate(NULL, kCFNumberIntType, &vendor), p = CFNumberCreate(NULL, kCFNumberIntType, &product);
	const void *keys[] = {CFSTR(kIOHIDVendorIDKey), CFSTR(kIOHIDProductIDKey)}, *vals[] = {v, p};
	CFDictionaryRef want = CFDictionaryCreate(NULL, keys, vals, 2, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
	IOHIDManagerSetDeviceMatching(hid, want);
	IOHIDManagerScheduleWithRunLoop(hid, CFRunLoopGetCurrent(), kCFRunLoopDefaultMode);
	IOReturn e = IOHIDManagerOpen(hid, kIOHIDOptionsTypeNone);
	if (e != kIOReturnSuccess) fprintf(stderr, "padbuzz: open 0x%x\n", e);
	fcntl(0, F_SETFL, fcntl(0, F_GETFL) | O_NONBLOCK);
	char buf[512];
	size_t have = 0;
	for (;;) {
		CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.004, false);
		ssize_t got = read(0, buf + have, sizeof buf - 1 - have);
		if (got == 0) break; // the game closed
		if (got > 0) {
			have += got;
			buf[have] = 0;
			char *line = buf, *end;
			while ((end = strchr(line, '\n'))) {
				int s, w, ms;
				if (sscanf(line, "%d %d %d", &s, &w, &ms) == 3) {
					force(s & 0xffff, w & 0xffff);
					shaking = 1;
					until = CFAbsoluteTimeGetCurrent() + ms / 1000.0;
				}
				line = end + 1;
			}
			have = strlen(line);
			memmove(buf, line, have + 1);
			if (have >= sizeof buf - 1) have = 0;
		}
		if (shaking && CFAbsoluteTimeGetCurrent() > until) {
			force(0, 0);
			shaking = 0;
		}
		if (getppid() == 1) break;
		usleep(3000);
	}
	force(0, 0);
	return 0;
}
