"""Run with python3 ofs/tests/cleanup/run.py from any directory."""
import os
from pathlib import Path
import signal
import subprocess
import time
import tempfile
from concurrent.futures import ThreadPoolExecutor

ofs = Path(os.environ.get("OFS_BIN", Path(__file__).resolve().parents[2] / "dist/ofs")).resolve()
with tempfile.TemporaryDirectory(prefix="ofs cleanup ") as root:
    work = Path(root)
    tmp = work / "scratch"
    tmp.mkdir()
    env = dict(os.environ, TMPDIR=str(tmp), OFS_SEMI="off", OFS_PROGRESS="plain")
    for key in ("OFS_QUARTZ_CACHE", "OFS_MAGMA_CACHE"):
        env.pop(key, None)

    def run(*args, fail=False):
        r = subprocess.run([ofs, *args], env=env, cwd=work, capture_output=True, timeout=60)
        assert (r.returncode != 0) == fail, (args, r.stdout, r.stderr)
        return r.stdout

    def job(pid, suffix, marked=True):
        path = tmp / f"ofs-job-{os.getuid()}-{pid}-{suffix}"
        path.mkdir()
        if marked:
            (path / ".ofs-job").touch()
        return path

    stale = job(99999999, "old123")
    active = job(os.getpid(), "act123")
    other = job(99999999, "own123", False)
    link = tmp / f"ofs-job-{os.getuid()}-99999999-lnk123"
    link.symlink_to(active)
    keep = {active, other, link}
    for name in ("user.s", "user.ll", "user.bc"):
        (work / name).write_text("keep")
    src = "hello.ofs"
    (work / src).write_text('vein main() -> void { echo("done"); }\n')
    run("build", src, "-o", "app")
    assert not stale.exists()
    assert subprocess.check_output([work / "app"]).strip() == b"done"
    assert set(tmp.iterdir()) == keep
    with ThreadPoolExecutor(3) as pool:
        tasks = [pool.submit(run, *args, src) for args in
                 (("run",), ("run", "--native"), ("refract", "--quiet"))]
        for task in tasks:
            assert b"done" in task.result()
    assert set(tmp.iterdir()) == keep
    run("build", src, "-o", "missing/app", fail=True)
    assert set(tmp.iterdir()) == keep
    # Kill a real process group, as a terminal would, and verify the next
    # command can reclaim a directory even when EXIT never ran.
    (work / "wait.ofs").write_text('vein main() -> void { while (true) { } }\n')
    for sig in (signal.SIGTERM, signal.SIGKILL):
        with subprocess.Popen([ofs, "run", "--native", "wait.ofs"], cwd=work,
                              env=env, start_new_session=True) as proc:
            try:
                deadline = time.monotonic() + 15
                while True:
                    jobs = list(tmp.glob(f"ofs-job-{os.getuid()}-{proc.pid}-*"))
                    if jobs and any(jobs[0].glob("ofs-run-*/wait")):
                        break
                    assert proc.poll() is None and time.monotonic() < deadline
                    time.sleep(0.02)
                run("clean")
                assert jobs[0].exists()
                os.killpg(proc.pid, sig)
                assert proc.wait(timeout=5) != 0
            finally:
                if proc.poll() is None:
                    os.killpg(proc.pid, signal.SIGKILL)
        if sig == signal.SIGKILL:
            assert jobs[0].exists()
            run("build", src, "-o", "app")
        assert set(tmp.iterdir()) == keep
    job(99999999, "bad123")
    run("clean")
    assert set(tmp.iterdir()) == keep and link.is_symlink()
    for name in ("user.s", "user.ll", "user.bc"):
        assert (work / name).read_text() == "keep"
    assert (work / "app").exists()
    print("OK: build, concurrent run/native/refract, linker failure, TERM/KILL, stale jobs, clean")
