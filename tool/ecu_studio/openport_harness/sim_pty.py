"""Run the external simulator CLI with a byte-transparent pty from creation."""

import pty
import runpy
import sys
import termios
import tty


def main():
    allocate = pty.openpty

    def open_raw():
        master, slave = allocate()
        # The simulator may emit startup replies before it publishes the path.
        # ICRNL would already have changed their CR bytes by then.
        tty.setraw(slave, termios.TCSANOW)
        return master, slave

    pty.openpty = open_raw
    del sys.argv[0]
    runpy.run_path(sys.argv[0], run_name="__main__")


if __name__ == "__main__":
    main()
