#!/usr/bin/env python3
"""Runs a program (agy or claude) in a terminal of its own inside the panel's, and passes everything through both ways:
  terminal.py <program> [args...]
Only the codes the panel's terminal (qmltermwidget) does not know are left out of the output: it prints the end of
them as text ("5;1u"), which pushed agy's logo out of shape after /clear and left a "u" above Claude's.
"""
import fcntl
import os
import pty
import re
import select
import signal
import sys
import termios
import tty

# the kitty keyboard codes (CSI = > < ? ... u) and the mode question (CSI ? ... $ p)
UNKNOWN = re.compile(rb"\x1b\[(?:[=<>?][0-9;:]*u|\?[0-9;]*\$p)")
# the start of one at the end of what has come so far
PARTIAL = re.compile(rb"\x1b(?:\[(?:[=<>?][0-9;:]{0,16}\$?)?)?$")
HOLD_S = 0.02                              # how long such a start waits for its rest


class Filter:
    def __init__(self):
        self.held = b""

    def feed(self, data):
        data = UNKNOWN.sub(b"", self.held + data)
        m = PARTIAL.search(data)
        cut = m.start() if m else len(data)
        self.held = data[cut:]
        return data[:cut]

    def flush(self):
        data, self.held = self.held, b""
        return data


def write_all(fd, data):
    while data:
        data = data[os.write(fd, data):]


def copy_size(src, dst):
    try:
        fcntl.ioctl(dst, termios.TIOCSWINSZ, fcntl.ioctl(src, termios.TIOCGWINSZ, b"\0" * 8))
    except OSError:
        pass


def relay(child, master):
    out, typed = Filter(), b""
    exited = os.pidfd_open(child)          # a helper agy leaves behind may keep the terminal open: watch agy itself
    os.set_blocking(master, False)
    while True:
        # nothing more is read from the panel while agy has not taken what was typed (a long paste)
        want = [master, exited] + ([0] if not typed else [])
        ready, writable, _ = select.select(want, [master] if typed else [], [], HOLD_S if out.held else None)
        if master in ready:
            try:
                data = os.read(master, 65536)
            except BlockingIOError:
                data = None
            except OSError:
                data = b""
            if data == b"":
                break
            if data:
                write_all(1, out.feed(data))
        elif exited in ready:              # it ended and everything it wrote has been read
            break
        elif out.held:
            write_all(1, out.flush())
        if 0 in ready:
            typed = os.read(0, 65536)
            if not typed:                  # the panel's terminal is gone
                break
        if typed:
            try:
                typed = typed[os.write(master, typed):]
            except BlockingIOError:
                pass
            except OSError:
                break
    write_all(1, out.flush())


def main():
    panel = os.dup(0)
    os.set_inheritable(panel, False)
    child, master = pty.fork()
    if child == 0:
        copy_size(panel, 0)                # before it starts, so it never sees an empty size
        for sig in (signal.SIGPIPE, signal.SIGXFSZ):   # Python ignores these, and the program would inherit that
            signal.signal(sig, signal.SIG_DFL)
        try:
            os.execvp(sys.argv[1], sys.argv[1:])
        except OSError as e:
            print(e, file=sys.stderr)
            os._exit(127)
    signal.signal(signal.SIGWINCH, lambda *_: copy_size(0, master))
    signal.signal(signal.SIGTERM, lambda *_: os.kill(child, signal.SIGTERM))   # the panel stops the session
    copy_size(0, master)
    saved = termios.tcgetattr(0)
    tty.setraw(0)
    try:
        relay(child, master)
    except OSError:
        pass
    finally:
        try:
            termios.tcsetattr(0, termios.TCSADRAIN, saved)
        except termios.error:
            pass
        os.close(master)                   # hangs up a program that is still running
    _, status = os.waitpid(child, 0)
    return os.waitstatus_to_exitcode(status) & 0xFF


if __name__ == "__main__":
    sys.exit(main())
