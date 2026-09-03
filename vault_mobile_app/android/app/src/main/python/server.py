import os
import time
import traceback

_server = None


def _log(files_dir: str, msg: str) -> None:
    try:
        with open(os.path.join(files_dir, "backend.log"), "a", encoding="utf-8") as f:
            f.write(f"{int(time.time())} python: {msg}\n")
    except Exception:
        pass


def start(files_dir: str) -> None:
    """Start the embedded VAULT FastAPI backend on 127.0.0.1:8000.

    Runs inside the Chaquopy Python runtime on a background thread. The
    database, uploads, and log files are written to the app's writable
    files directory so the backend survives on-device without an external
    server or network.
    """
    _log(files_dir, "server.start called")
    try:
        os.chdir(files_dir)
        os.makedirs(os.path.join(files_dir, "uploads"), exist_ok=True)

        os.environ.setdefault("VAULT_ENVIRONMENT", "development")
        os.environ["VAULT_DATABASE_URL"] = (
            "sqlite+aiosqlite:///" + os.path.join(files_dir, "vault_dev.db").replace("\\", "/")
        )
        os.environ["VAULT_UPLOAD_DIR"] = os.path.join(files_dir, "uploads")

        _log(files_dir, "importing uvicorn and app")
        import uvicorn

        from app.main import app

        global _server
        config = uvicorn.Config(app, host="127.0.0.1", port=8000, log_level="info")
        _server = uvicorn.Server(config)
        _log(files_dir, "uvicorn server.run() starting")
        _server.run()
        _log(files_dir, "uvicorn server.run() exited")
    except Exception:
        _log(files_dir, "FATAL: " + traceback.format_exc())
        raise


def stop() -> None:
    global _server
    if _server is not None:
        _server.should_exit = True
        _server.force_exit = True
