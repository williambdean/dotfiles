import argparse
import gc
import json
import os
import subprocess
import sys
import time
import signal
from pathlib import Path

from jupyter_client import BlockingKernelClient


# CLI-provided project name (set at runtime from parsed args)
CLI_PROJECT = None


def project_name():
    # Priority: CLI flag > HARNESS_PROJECT env var > discover from cwd
    if CLI_PROJECT:
        return CLI_PROJECT
    env_proj = os.environ.get("HARNESS_PROJECT")
    if env_proj:
        return env_proj

    root = Path.cwd().resolve()
    git_dir = root / ".git"
    while not git_dir.exists():
        parent = root.parent
        if parent == root:
            break
        root = parent
        git_dir = root / ".git"
    return root.name


def harness_dir():
    return Path("/tmp") / "harness" / project_name()


def get_kernel_file(session="default"):
    filename = "kernel.json" if session == "default" else f"kernel_{session}.json"
    return harness_dir() / filename


def start_kernel(session="default", use_repl=False, force=False):
    kernel_file = get_kernel_file(session).absolute()
    kernel_file.parent.mkdir(parents=True, exist_ok=True)
    if kernel_file.exists():
        if force:
            print(
                f"Force flag set; stopping existing session '{session}'...",
                file=sys.stderr,
            )
            stop_kernel(session=session)
        else:
            print(
                f"Error: Connection file already exists: {kernel_file}", file=sys.stderr
            )
            print(
                "Use --force to stop the existing session and restart.", file=sys.stderr
            )
            sys.exit(1)

    # Force the kernel to use IPC transport (local-only) and bind to localhost.
    # IPC avoids TCP and removes the "running over TCP without encryption" warning
    # on platforms/zmq builds that support IPC. We also set ip to 127.0.0.1
    # as a fallback to ensure the kernel doesn't bind to all interfaces.
    cmd = [
        "uv",
        "run",
        "python",
        "-m",
        "ipykernel_launcher",
        f"--f={kernel_file}",
        "--IPKernelApp.transport=ipc",
        "--IPKernelApp.ip=127.0.0.1",
    ]

    print(f"Starting kernel '{session}'...", file=sys.stderr)

    subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    for _ in range(20):
        if kernel_file.exists():
            break
        time.sleep(0.5)

    if not kernel_file.exists():
        print(f"Error: Kernel failed to create {kernel_file}", file=sys.stderr)
        sys.exit(1)

    init_code = f"""
import os
import tempfile
from pathlib import Path

%load_ext autoreload
%autoreload 2

_harness_tmp = Path(tempfile.gettempdir()) / "harness" / "{project_name()}"
_harness_tmp.mkdir(parents=True, exist_ok=True)
os.environ["HARNESS_TMP"] = str(_harness_tmp)

print(f"Harness initialized. Temp plots directory: {{_harness_tmp}}")
"""
    send_code(init_code.strip(), session=session, silent=True)

    if use_repl:
        console(session=session)
    else:
        print(str(kernel_file))


def send_code(code, session="default", is_file=False, silent=False, detach=False):
    kernel_file = get_kernel_file(session)
    if not kernel_file.exists():
        print(
            f"Error: Connection file not found for session '{session}'", file=sys.stderr
        )
        sys.exit(1)

    if is_file:
        with open(code, "r") as f:
            code_to_run = f.read()
    else:
        code_to_run = code

    with open(kernel_file) as f:
        connection_info = json.load(f)

    client = BlockingKernelClient()
    client.load_connection_info(connection_info)
    client.start_channels()
    try:
        # store_history=True is key for SLIME-like sync with other consoles
        msg_id = client.execute(code_to_run, store_history=True)

        if detach:
            print(f"Detached: task submitted to session '{session}'", file=sys.stderr)
            return

        has_error = False
        finished = False
        idle_timeout = 120  # max seconds to wait for kernel to finish
        start = time.time()
        while not finished and (time.time() - start) < idle_timeout:
            try:
                msg = client.get_iopub_msg(timeout=0.5)
                msg_type = msg["msg_type"]
                content = msg["content"]
                parent_id = msg.get("parent_header", {}).get("msg_id")

                if parent_id != msg_id:
                    continue

                if msg_type == "stream":
                    out = sys.stdout if content["name"] == "stdout" else sys.stderr
                    print(content["text"], end="", flush=True, file=out)
                elif msg_type == "execute_result":
                    if not silent:
                        print(content["data"].get("text/plain", ""), flush=True)
                elif msg_type == "error":
                    has_error = True
                    print("\n".join(content["traceback"]), file=sys.stderr, flush=True)
                elif msg_type == "status":
                    if content["execution_state"] == "idle":
                        finished = True
            except Exception:
                # Fallback check for shell reply on timeout
                try:
                    reply = client.get_shell_msg(timeout=0.1)
                    if reply.get("parent_header", {}).get("msg_id") == msg_id:
                        if reply["content"]["status"] == "error":
                            has_error = True
                except Exception:
                    continue
    finally:
        client.stop_channels()
        time.sleep(0.05)
        gc.collect()

    if has_error:
        sys.exit(1)


def stop_kernel(session="default"):
    kernel_file = get_kernel_file(session)
    if not kernel_file.exists():
        print(f"No kernel file found for session '{session}'.", file=sys.stderr)
        return

    client = None
    try:
        with open(kernel_file) as f:
            connection_info = json.load(f)

        client = BlockingKernelClient()
        client.load_connection_info(connection_info)
        client.start_channels()
        client.shutdown()
    except Exception as e:
        print(f"Warning: Could not send graceful shutdown: {e}", file=sys.stderr)
    finally:
        if client is not None:
            try:
                client.stop_channels()
            except Exception:
                pass
        time.sleep(0.05)
        gc.collect()

    if kernel_file.exists():
        kernel_file.unlink()
        print(f"Removed {kernel_file}", file=sys.stderr)


def kill_kernel(session="default", force=False, dry_run=False):
    """Forcefully kill kernel processes associated with a session.

    Strategy:
    1. Try graceful shutdown via existing stop_kernel()
    2. If kernel still appears alive, search the process table (limited to the
       current user) for commands containing the connection file path and send
       SIGTERM, then optionally SIGKILL.
    3. Remove the connection file if present.

    dry_run only reports what would be done without sending any signals.
    """
    kernel_file = get_kernel_file(session)
    if not kernel_file.exists():
        print(f"No kernel file found for session '{session}'.", file=sys.stderr)
        return

    # 1) Attempt graceful shutdown
    if dry_run:
        print(
            f"[dry-run] Would attempt graceful shutdown of session '{session}'",
            file=sys.stderr,
        )
    else:
        try:
            stop_kernel(session=session)
        except Exception:
            # stop_kernel already prints warnings; proceed to forceful cleanup
            pass

    if not kernel_file.exists():
        if dry_run:
            print(
                f"[dry-run] Graceful shutdown would remove {kernel_file}",
                file=sys.stderr,
            )
        return

    # 2) Find processes (owned by the current user) referencing the connection file
    try:
        ps = subprocess.run(
            ["ps", "-ax", "-o", "pid=,uid=,command="], capture_output=True, text=True
        )
        lines = ps.stdout.splitlines()
    except Exception as e:
        print(f"Warning: could not list processes: {e}", file=sys.stderr)
        lines = []

    uid = os.getuid()
    needle = str(kernel_file)
    pids = []
    for line in lines:
        parts = line.strip().split(None, 2)
        if len(parts) != 3:
            continue
        pid_str, uid_str, cmd = parts
        if uid_str != str(uid):
            continue
        if needle in cmd:
            try:
                pids.append(int(pid_str))
            except ValueError:
                continue

    if not pids:
        print(
            f"Warning: no processes found matching {kernel_file} for uid {uid}",
            file=sys.stderr,
        )
        return

    if dry_run:
        print(
            f"[dry-run] Would terminate PIDs: {', '.join(str(p) for p in pids)}",
            file=sys.stderr,
        )
        return

    # 3) Send SIGTERM first
    for pid in pids:
        try:
            print(f"Terminating PID {pid}...", file=sys.stderr)
            os.kill(pid, signal.SIGTERM)
        except Exception as e:
            print(f"Warning: failed to terminate {pid}: {e}", file=sys.stderr)

    # Wait briefly for processes to exit
    remaining = []
    for _ in range(10):
        time.sleep(0.3)
        remaining = []
        for pid in pids:
            try:
                os.kill(pid, 0)
                remaining.append(pid)
            except OSError:
                pass
        if not remaining:
            break

    # 4) If still remaining and force requested, escalate to SIGKILL
    if remaining and force:
        for pid in remaining:
            try:
                print(f"Killing PID {pid}...", file=sys.stderr)
                os.kill(pid, signal.SIGKILL)
            except Exception as e:
                print(f"Warning: failed to kill {pid}: {e}", file=sys.stderr)

    # 5) Remove the connection file if it still exists
    if kernel_file.exists():
        try:
            kernel_file.unlink()
            print(f"Removed {kernel_file}", file=sys.stderr)
        except Exception as e:
            print(f"Warning: could not remove {kernel_file}: {e}", file=sys.stderr)


def locate(session="default"):
    kernel_file = get_kernel_file(session)
    if kernel_file.exists():
        print(str(kernel_file.absolute()))
    else:
        print(f"Error: Session '{session}' not found", file=sys.stderr)
        sys.exit(1)


def show_path():
    print(Path(__file__).resolve())


def list_sessions():
    hdir = harness_dir()
    if not hdir.exists():
        print("No sessions found.")
        return

    sessions = []
    for f in sorted(hdir.iterdir()):
        if f.name.startswith("kernel") and f.suffix == ".json":
            name = f.name.removeprefix("kernel_").removesuffix(".json")
            if name == "kernel":
                name = "default"
            else:
                name = name
            alive = _check_alive(f)
            sessions.append((name, str(f), alive))

    if not sessions:
        print("No sessions found.")
        return

    # Build rows first so we can compute dynamic widths for neat alignment
    header_session = "Session"
    header_status = "Status"
    header_conn = "Connection File"

    rows = []
    for name, path, alive in sessions:
        status = "alive" if alive else "dead"
        rows.append((name, status, path))

    name_w = max(len(header_session), max((len(r[0]) for r in rows), default=0))
    status_w = max(len(header_status), max((len(r[1]) for r in rows), default=0))
    conn_w = max(len(header_conn), max((len(r[2]) for r in rows), default=0))

    # Format header and rows
    header = f"{header_session:<{name_w}}  {header_status:<{status_w}}  {header_conn}"
    formatted_rows = [f"{r[0]:<{name_w}}  {r[1]:<{status_w}}  {r[2]}" for r in rows]

    # Separator length should cover the longest printed line (or at least 60)
    max_line_len = max(len(header), max((len(r) for r in formatted_rows), default=0))
    sep_len = max(60, max_line_len)

    print(header)
    print("-" * sep_len)
    for line in formatted_rows:
        print(line)


def _check_alive(kernel_file):
    client = None
    try:
        with open(kernel_file) as f:
            connection_info = json.load(f)
        client = BlockingKernelClient()
        client.load_connection_info(connection_info)
        client.start_channels()
        msg_id = client.execute("import sys; sys.stdout.write('ping')", timeout=1)
        client.get_shell_msg(timeout=2)
        return True
    except Exception:
        return False
    finally:
        if client is not None:
            try:
                client.stop_channels()
            except Exception:
                pass


def console(session="default"):
    kernel_file = get_kernel_file(session)
    if not kernel_file.exists():
        print(
            f"Error: Session '{session}' not found. Did you start it?", file=sys.stderr
        )
        sys.exit(1)

    # Use jupyter console with flags to show output from other clients (like our 'send' command)
    cmd = [
        "uv",
        "run",
        "jupyter",
        "console",
        "--existing",
        str(kernel_file.absolute()),
        "--ZMQTerminalInteractiveShell.include_other_output=True",
        "--ZMQTerminalInteractiveShell.other_output_prefix=[Remote] ",
    ]

    print(
        f"Connecting to session '{session}'... (Press Ctrl-D to exit)", file=sys.stderr
    )
    try:
        subprocess.run(cmd)
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Agnostic Headless Kernel CLI")
    parser.add_argument(
        "-p",
        "--project",
        help="Project name to use for the harness directory (overrides HARNESS_PROJECT)",
    )
    parser.add_argument(
        "-s",
        "--session",
        dest="session_pre",
        help="Session name (before subcommand)",
    )
    subparsers = parser.add_subparsers(dest="command")

    def add_session_args(subparser):
        subparser.add_argument(
            "-s",
            "--session",
            dest="session_opt",
            metavar="session",
            help="Session name (after subcommand)",
        )
        subparser.add_argument(
            "session_pos",
            nargs="?",
            metavar="session",
            help="Session name",
        )

    start_p = subparsers.add_parser("start")
    start_p.add_argument(
        "--repl", action="store_true", help="Start with a visible interactive REPL"
    )
    start_p.add_argument(
        "-f", "--force", action="store_true", help="Stop existing session and restart"
    )
    add_session_args(start_p)

    stop_p = subparsers.add_parser("stop")
    add_session_args(stop_p)

    locate_p = subparsers.add_parser("locate")
    add_session_args(locate_p)

    console_p = subparsers.add_parser("console")
    add_session_args(console_p)

    subparsers.add_parser("path", help="Print the absolute path of this script")
    subparsers.add_parser("ps", help="List active kernel sessions")

    kill_p = subparsers.add_parser(
        "kill", help="Attempt to kill kernel processes for a session"
    )
    kill_p.add_argument(
        "-f",
        "--force",
        action="store_true",
        help="Escalate to SIGKILL if processes don't exit after SIGTERM",
    )
    kill_p.add_argument(
        "--dry-run",
        action="store_true",
        help="Show what would be terminated without killing anything",
    )
    add_session_args(kill_p)

    exec_p = subparsers.add_parser("exec", help="Execute a code string directly")
    exec_p.add_argument(
        "code", nargs="?", default="-", help="Code to execute, or '-' for stdin"
    )
    exec_p.add_argument(
        "-d",
        "--detach",
        action="store_true",
        help="Submit and return immediately (don't wait for result)",
    )
    exec_p.add_argument(
        "-s",
        "--session",
        dest="session_opt",
        metavar="session",
        help="Session name (after subcommand)",
    )

    send_p = subparsers.add_parser("send")
    send_p.add_argument(
        "source",
        nargs="?",
        default="-",
        help="File path, code string, or '-' for stdin",
    )
    send_p.add_argument("--code", action="store_true", help="Treat source as raw code")
    send_p.add_argument(
        "-d",
        "--detach",
        action="store_true",
        help="Submit and return immediately (don't wait for result)",
    )
    send_p.add_argument(
        "-s",
        "--session",
        dest="session_opt",
        metavar="session",
        help="Session name (after subcommand)",
    )

    args = parser.parse_args()

    # If CLI project was provided, set the module-level override used by project_name()
    if args.project:
        CLI_PROJECT = args.project

    # Resolve session from any position: after-subcommand -s > before-subcommand -s
    # > positional right after the subcommand > default
    session = (
        getattr(args, "session_opt", None)
        or getattr(args, "session_pre", None)
        or getattr(args, "session_pos", None)
        or "default"
    )

    if args.command == "start":
        start_kernel(session=session, use_repl=args.repl, force=args.force)
    elif args.command == "stop":
        stop_kernel(session=session)
    elif args.command == "locate":
        locate(session=session)
    elif args.command == "console":
        console(session=session)
    elif args.command == "exec":
        if args.code == "-":
            source_code = sys.stdin.read()
        else:
            source_code = args.code
        send_code(source_code, session=session, is_file=False, detach=args.detach)
    elif args.command == "path":
        show_path()
    elif args.command == "ps":
        list_sessions()
    elif args.command == "kill":
        kill_kernel(session=session, force=args.force, dry_run=args.dry_run)
    elif args.command == "send":
        if args.source == "-":
            source_code = sys.stdin.read()
            send_code(
                source_code, session=session, is_file=False, detach=args.detach
            )
        elif args.code:
            send_code(
                args.source, session=session, is_file=False, detach=args.detach
            )
        else:
            # Check if it's a file, otherwise treat as code if it doesn't look like a path
            path = Path(args.source)
            if path.exists() and path.is_file():
                send_code(
                    args.source, session=session, is_file=True, detach=args.detach
                )
            else:
                send_code(
                    args.source, session=session, is_file=False, detach=args.detach
                )
    else:
        parser.print_help()
