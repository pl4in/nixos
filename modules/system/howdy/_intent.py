"""Asks for the Copilot key before sudo looks for a face.

Run as root by pam_exec. Exits 0 only on a fresh press of the Copilot key on
the built-in keyboard; anything else falls through to the password.
Watches the keyboard whatever has focus, so typing anywhere ends the wait.
"""

import ctypes
import fcntl
import json
import os
import pwd
import select
import signal
import struct
import termios
import time

# only the keyboard's own driver can put events here: the node is root-only,
# software can't fake devices (/dev/uinput is root-only too), and the
# compositor's virtual keyboards never reach evdev
KEYBOARD = "/dev/input/by-path/platform-i8042-serio-0-event-kbd"
LOCK = "/run/howdy-intent.lock"
# what's waiting, for the bar to show; empty otherwise
REQUEST = "/run/howdy-intent.json"
PROMPT = b"[sudo] copilot key for face, any other key for password: "
BUSY = b"[sudo] another sudo is waiting for the copilot key\r\n"
TIMEOUT = 10
PR_SET_PDEATHSIG = 1

EVENT = struct.Struct("llHHi")  # struct input_event on 64-bit
EV_KEY = 1
RELEASE, PRESS = 0, 1
# the Copilot key arrives as LeftMeta, LeftShift, F23
KEY_F23 = 193
# ctrl, shift, alt and meta, both sides
MODIFIERS = {29, 97, 42, 54, 56, 100, 125, 126}


def keys(fd, seconds):
    """Yields (code, value) for key events until the time runs out."""
    deadline = time.monotonic() + seconds
    while (left := deadline - time.monotonic()) > 0:
        if not select.select([fd], [], [], left)[0]:
            return
        try:
            data = os.read(fd, EVENT.size * 64)
        except BlockingIOError:
            continue
        for _, _, kind, code, value in EVENT.iter_unpack(data):
            if kind == EV_KEY:
                yield code, value


def first_key(keyboard):
    """The first fresh press of a non-modifier key, or None on the timeout."""
    for code, value in keys(keyboard, TIMEOUT):
        if value == PRESS and code not in MODIFIERS:
            return code
    return None


def open_tty():
    """The terminal sudo was run from, or None.

    pam_exec starts the helper in a new session, so there's no /dev/tty;
    sudo names its terminal in PAM_TTY instead.
    """
    name = os.environ.get("PAM_TTY", "")
    if not name:
        return None
    path = name if name.startswith("/dev/") else "/dev/" + name
    try:
        fd = os.open(
            path, os.O_RDWR | os.O_NOCTTY | os.O_NOFOLLOW | os.O_CLOEXEC
        )
    except OSError:
        return None
    try:
        owner = pwd.getpwnam(os.environ.get("PAM_USER", "")).pw_uid
    except KeyError:
        owner = None
    # only ever a terminal of the user asking
    if os.isatty(fd) and os.fstat(fd).st_uid == owner:
        return fd
    os.close(fd)
    return None


def process(pid):
    """A process's pid and start time; unlike the pid alone, never reused."""
    with open(f"/proc/{pid}/stat", "rb") as stat:
        fields = stat.read().rsplit(b")", 1)[1].split()
    return b"%d %s" % (pid, fields[19])


def ancestry(pid, depth=3):
    """The names of the processes above pid, nearest first."""
    names = []
    while len(names) < depth:
        try:
            with open(f"/proc/{pid}/stat", "rb") as stat:
                pid = int(stat.read().rsplit(b")", 1)[1].split()[1])
            if pid <= 1:
                break
            with open(f"/proc/{pid}/comm") as comm:
                names.append(comm.read().strip())
        except (OSError, ValueError):
            break
    return names


def unwrap(argv):
    """Splits sudo env VAR=value ... command into the variable names set
    and the command, its program by name rather than store path.
    """
    names = []
    if argv[1:2] == ["env"]:
        rest = argv[2:]
        while rest:
            arg = rest.pop(0)
            if arg in ("-u", "--unset"):
                rest = rest[1:]
            elif arg == "--":
                break
            elif arg.startswith("-"):
                continue
            elif "=" in arg:
                names.append(arg.split("=", 1)[0])
            else:
                rest.insert(0, arg)
                break
        argv = argv[:1] + rest
    if len(argv) > 1 and not argv[1].startswith("-"):
        argv[1] = os.path.basename(argv[1])
    return names, argv


def cmdline(pid):
    """A process's arguments, its program by name rather than path."""
    with open(f"/proc/{pid}/cmdline", "rb") as f:
        argv = [a.decode(errors="replace") for a in f.read().split(b"\0")]
    argv = [a for a in argv if a]
    return [os.path.basename(argv[0])] + argv[1:] if argv else []


def announce(sudo):
    """Publishes the request; the fd to clear it with, or None."""
    try:
        names, argv = unwrap(["sudo"] + cmdline(sudo)[1:])
        # the job's leader is what was typed at the shell: sudo itself, or
        # the tool that runs it (nh os switch, not its internal sudo call)
        leader = os.getpgid(sudo)
        request = {
            "job": " ".join(cmdline(leader)) if leader != sudo else "",
            "command": " ".join(argv),
            "env": names,
            "from": ancestry(leader),
            "tty": os.environ.get("PAM_TTY", "").removeprefix("/dev/"),
            "deadline": int((time.time() + TIMEOUT) * 1000),
            "timeout": TIMEOUT * 1000,
        }
        fd = os.open(
            REQUEST,
            os.O_WRONLY | os.O_CREAT | os.O_TRUNC | os.O_NOFOLLOW
            | os.O_CLOEXEC,
            0o644,
        )
    except OSError:
        return None
    try:
        os.fchmod(fd, 0o644)
        os.write(fd, json.dumps(request).encode())
    except OSError:
        pass
    return fd


def interrupt(signum, frame):
    raise SystemExit(1)


def main():
    for signum in (signal.SIGHUP, signal.SIGINT, signal.SIGTERM):
        signal.signal(signum, interrupt)
    # outside the terminal's session Ctrl+C never reaches here, only sudo;
    # end with it rather than leave the terminal silent
    parent = os.getppid()
    ctypes.CDLL(None, use_errno=True).prctl(PR_SET_PDEATHSIG, signal.SIGTERM)
    if os.getppid() != parent:
        return 1

    tty = open_tty()
    if tty is None:
        return 1  # nowhere to ask, so nobody to ask

    # one waiting request at a time, so one press can't approve two
    lock = os.open(
        LOCK, os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW | os.O_CLOEXEC, 0o600
    )
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        os.write(tty, BUSY)
        return 1

    # sudo runs the whole stack again after a wrong password; ask once per
    # sudo, so its retries stay at the password
    sudo = process(parent)
    if os.pread(lock, 64, 0) == sudo:
        return 1
    os.ftruncate(lock, 0)
    os.pwrite(lock, sudo, 0)

    # opened before the prompt, so only presses made after it count
    keyboard = os.open(KEYBOARD, os.O_RDONLY | os.O_NONBLOCK | os.O_CLOEXEC)

    saved = termios.tcgetattr(tty)
    silent = termios.tcgetattr(tty)
    silent[3] &= ~termios.ECHO
    termios.tcsetattr(tty, termios.TCSANOW, silent)
    key = None
    request = None
    try:
        request = announce(parent)
        os.write(tty, PROMPT)
        key = first_key(keyboard)
        if key is not None:
            # the key only chooses, as sudo's prompt discards typed-ahead
            # input anyway; its input reaches the terminal after its event
            # does, so wait for it before echo comes back
            for code, value in keys(keyboard, 1):
                if (code, value) == (key, RELEASE):
                    break
            time.sleep(0.05)
            termios.tcflush(tty, termios.TCIFLUSH)
    finally:
        if request is not None:
            os.ftruncate(request, 0)
        # unless sudo has died and the shell has set the terminal up since
        if termios.tcgetattr(tty) == silent:
            os.write(tty, b"\r\033[K")
            termios.tcsetattr(tty, termios.TCSANOW, saved)
    return 0 if key == KEY_F23 else 1


# exit straight away: sudo's prompt turns echo off again only once this ends
os._exit(main())
