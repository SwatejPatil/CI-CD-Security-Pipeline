"""
Sample Flask app — intentionally contains vulnerabilities for scanner demonstration.
DO NOT deploy to production.
"""

import hashlib
import os
import subprocess

from flask import Flask, request, jsonify

app = Flask(__name__)

# VULNERABILITY: hardcoded secret (bandit B105)
SECRET_KEY = "super-secret-hardcoded-key-123"


@app.route("/health")
def health():
    return jsonify({"status": "ok"})


@app.route("/user/<username>")
def get_user(username):
    # VULNERABILITY: SQL injection via string formatting (bandit B608)
    query = f"SELECT * FROM users WHERE name = '{username}'"
    # (illustrative — no real DB connection)
    return jsonify({"query": query})


@app.route("/exec")
def run_cmd():
    # VULNERABILITY: OS command injection (bandit B602)
    cmd = request.args.get("cmd", "echo hello")
    result = subprocess.run(cmd, shell=True, capture_output=True, text=True)
    return jsonify({"output": result.stdout})


@app.route("/hash")
def weak_hash():
    # VULNERABILITY: use of weak MD5 hash (bandit B324)
    data = request.args.get("data", "")
    return jsonify({"hash": hashlib.md5(data.encode()).hexdigest()})


if __name__ == "__main__":
    # VULNERABILITY: debug=True in production (bandit B201)
    app.run(debug=True, host="0.0.0.0", port=5000)
