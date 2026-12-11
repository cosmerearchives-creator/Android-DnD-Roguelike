"""Keep release helper programs from flashing console windows on Windows.

Importing this module makes every program started with subprocess run without
a visible window, unless the caller already chose its own creation flags.
"""
import subprocess
import sys

if sys.platform == "win32" and not getattr(subprocess.Popen, "_hidden_windows", False):
    _original_init = subprocess.Popen.__init__

    def _hidden_init(self, *args, **kwargs):
        if not kwargs.get("creationflags"):
            kwargs["creationflags"] = subprocess.CREATE_NO_WINDOW
        _original_init(self, *args, **kwargs)

    subprocess.Popen.__init__ = _hidden_init
    subprocess.Popen._hidden_windows = True
