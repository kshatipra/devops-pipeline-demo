"""A very small web service that converts temperatures. The interesting part is around it."""

import math
import os

from flask import Flask, jsonify, request

ABSOLUTE_ZERO = -273.15  # °C

app = Flask(__name__)


@app.get("/fahrenheit")
def fahrenheit():
    try:
        celsius = float(request.args["celsius"])
    except (KeyError, ValueError):
        return jsonify(error="use /fahrenheit?celsius=20"), 400
    if not math.isfinite(celsius) or celsius < ABSOLUTE_ZERO:
        return jsonify(error="not a possible temperature"), 400
    return jsonify(celsius=celsius, fahrenheit=round(celsius * 9 / 5 + 32, 2))


@app.get("/health")
def health():
    """The deploy script asks this before it trusts a new version."""
    return jsonify(status="ok", version=os.environ.get("APP_VERSION", "dev"))
