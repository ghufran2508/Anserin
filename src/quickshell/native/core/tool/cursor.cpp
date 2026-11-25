// anserin-core watch cursor: streams global cursor coordinates ("x y") from Hyprland's IPC socket
// with zero subprocess spawns and automatic idle backoff (60 Hz while moving, ~20 Hz when still).
// Dies automatically when its parent exits (becomeWatcher).
#include "common.h"

#include <csignal>
#include <cstdio>
#include <limits>
#include <string>

namespace core {

namespace {
volatile sig_atomic_t gCursorStop = 0;
void onCursorSignal(int) { gCursorStop = 1; }

bool readCursorPos(int &x, int &y)
{
    const std::string resp = hyprRequest("cursorpos");
    if (resp.empty()) return false;
    return std::sscanf(resp.c_str(), "%d, %d", &x, &y) == 2;
}
} // namespace

int cursorCommand(int argc, char **argv)
{
    const bool watch = argc > 0 && std::string(argv[0]) == "watch";
    if (!watch) {
        int x = 0, y = 0;
        if (!readCursorPos(x, y)) return 1;
        std::printf("%d %d\n", x, y);
        std::fflush(stdout);
        return 0;
    }

    becomeWatcher();
    std::signal(SIGTERM, onCursorSignal);
    std::signal(SIGINT, onCursorSignal);
    std::signal(SIGHUP, onCursorSignal);
    std::signal(SIGPIPE, onCursorSignal);

    int lastX = std::numeric_limits<int>::min();
    int lastY = std::numeric_limits<int>::min();
    int stillTicks = 0;
    int failTicks = 0;

    while (!gCursorStop) {
        int x = 0, y = 0;
        if (readCursorPos(x, y)) {
            failTicks = 0;
            if (x != lastX || y != lastY) {
                lastX = x;
                lastY = y;
                stillTicks = 0;
                if (std::printf("%d %d\n", x, y) < 0 || std::fflush(stdout) != 0) break;
            } else if (stillTicks < 20) {
                ++stillTicks;
            }
        } else {
            if (++failTicks >= 20) return 1;
        }
        sleepMs(stillTicks >= 15 ? 50 : 16);
    }
    return 0;
}

} // namespace core
