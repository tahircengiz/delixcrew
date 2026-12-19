"""I050 (K731): helpers for the hook timing checks in tests/*_tests.sh. A limit in seconds becomes a multiple of a
baseline that the same check measures in the same attempt, never below the old limit (K733), and a failing check is
measured again, at most 3 attempts in all, so a loaded machine does not turn it red while superlinear growth still
does. Not a test file: the suite runs only tests/*_tests.sh. Python 3.9 standard library only."""
import subprocess
import sys
import time

ATTEMPTS = 3


def run_hook(path, data, timeout=60):
    """A function that runs the hook script at path once, with data on stdin."""
    def run():
        subprocess.run([sys.executable, path], input=data, capture_output=True, text=True, timeout=timeout)
    return run


def best(fn, n=3):
    """The least wall time in seconds of n calls of fn(); infinity as soon as one call times out."""
    runs = []
    for _ in range(n):
        start = time.perf_counter()
        try:
            fn()
        except subprocess.TimeoutExpired:
            return float("inf")
        runs.append(time.perf_counter() - start)
    return min(runs)


def attempts(check, n=ATTEMPTS):
    """Call check() -> (ok, text) up to n times; the first passing result, otherwise the last one."""
    for _ in range(n):
        ok, text = check()
        if ok:
            break
    return ok, text
