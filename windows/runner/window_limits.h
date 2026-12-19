#ifndef RUNNER_WINDOW_LIMITS_H_
#define RUNNER_WINDOW_LIMITS_H_

// Logical minimum size of the desktop window at 96 dpi. Keeps the wide
// workspace, sidebar and two-column content readable instead of letting the
// Win32 window collapse to a phone-sized strip with overflowing cards.
constexpr int kMinWindowWidth = 1000;
constexpr int kMinWindowHeight = 640;

#endif  // RUNNER_WINDOW_LIMITS_H_
