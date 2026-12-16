import os
import socket

from flask import Flask

app = Flask(__name__)

VERSION = os.environ.get("APP_VERSION", "dev")
GREETING = os.environ.get("APP_GREETING", "Hello from the ACS730 API")
ENVIRONMENT = os.environ.get("APP_ENV", "local")


@app.get("/")
def index():
    return {
        "service": "final-api",
        "greeting": GREETING,
        "version": VERSION,
        "environment": ENVIRONMENT,
        "pod": socket.gethostname(),
    }, 200


@app.get("/healthz")
def healthz():
    return {"status": "ok", "version": VERSION}, 200
