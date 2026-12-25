"""Small HR application used as the protected resource in the lab. All data is fake."""
import csv
import io
import logging
import os
import sys

import psycopg
from flask import Flask, Response, redirect, render_template_string, request, session, url_for
from werkzeug.security import check_password_hash

PAGE = """<!doctype html><html lang="fr"><meta charset="utf-8"><title>{{ site }}</title>
<style>body{font:16px system-ui;max-width:50rem;margin:3rem auto;padding:0 1rem}
td,th{padding:.4rem .8rem;text-align:left;border-bottom:1px solid #ccc}</style>
<h1>{{ site }}</h1>
{% if rows is none %}
{% if error %}<p role="alert">{{ error }}</p>{% endif %}
<form method="post"><p><label>Utilisateur <input name="username" required></label>
<p><label>Mot de passe <input name="password" type="password" required></label>
<p><button>Se connecter</button></form>
{% else %}
<p>Connecté : {{ user }} · <a href="{{ url_for('export') }}">Exporter (CSV)</a> ·
<a href="{{ url_for('logout') }}">Se déconnecter</a>
<table><tr><th>Nom<th>Service<th>Salaire</tr>
{% for r in rows %}<tr><td>{{ r[0] }}<td>{{ r[1] }}<td>{{ r[2] }}</tr>{% endfor %}</table>
{% endif %}</html>"""

app = Flask(__name__)
app.secret_key = os.environ["SECRET_KEY"]
app.config.update(SESSION_COOKIE_HTTPONLY=True, SESSION_COOKIE_SAMESITE="Lax")
SITE = os.environ.get("SITE_NAME", "Portail RH")

# One line per event on stdout: Wazuh reads these later.
log = logging.getLogger("pfa")
log.setLevel(logging.INFO)
log.addHandler(logging.StreamHandler(sys.stdout))


def query(sql: str, params: tuple = ()) -> list[tuple]:
    with psycopg.connect(os.environ["DATABASE_URL"]) as connection:
        return connection.execute(sql, params).fetchall()


def audit(event: str, user: str) -> None:
    # !r escapes line breaks, so a username cannot forge a log line
    log.info("pfa-app event=%s user=%r src=%s", event, user, request.remote_addr)


def employees() -> list[tuple]:
    return query("SELECT name, department, salary FROM employees ORDER BY id")


@app.get("/health")
def health():
    query("SELECT 1")
    return "ok"


@app.route("/login", methods=["GET", "POST"])
def login():
    error = None
    if request.method == "POST":
        user = request.form.get("username", "")
        found = query("SELECT password_hash FROM users WHERE username = %s", (user,))
        if found and check_password_hash(found[0][0], request.form.get("password", "")):
            session.clear()
            session["user"] = user
            audit("login_success", user)
            return redirect(url_for("index"))
        audit("login_failed", user)
        error = "Identifiants incorrects"
    page = render_template_string(PAGE, site=SITE, rows=None, error=error)
    return page, 401 if error else 200


@app.get("/logout")
def logout():
    session.clear()
    return redirect(url_for("login"))


@app.get("/")
def index():
    if "user" not in session:
        return redirect(url_for("login"))
    return render_template_string(PAGE, site=SITE, rows=employees(), user=session["user"])


@app.get("/export.csv")
def export():
    if "user" not in session:
        return redirect(url_for("login"))
    out = io.StringIO()
    writer = csv.writer(out)
    writer.writerow(["name", "department", "salary"])
    writer.writerows(employees())
    audit("export", session["user"])
    return Response(out.getvalue(), mimetype="text/csv")
