"""Run inside the container, against the real database (see docs/local-site.md)."""
import logging
import os

import pytest

import app as application
import seed


@pytest.fixture
def client():
    seed.main()
    application.app.config["TESTING"] = True
    return application.app.test_client()


def sign_in(client, password=None):
    return client.post("/login", data={
        "username": os.environ["APP_USER"],
        "password": password or os.environ["APP_PASSWORD"],
    })


@pytest.mark.parametrize("path", ["/", "/export.csv"])
def test_data_requires_login(client, path):
    response = client.get(path)
    assert response.status_code == 302
    assert response.location.endswith("/login")


def test_wrong_password_is_refused_and_logged(client, caplog):
    with caplog.at_level(logging.INFO, logger="pfa"):
        assert sign_in(client, "wrong").status_code == 401
    assert "event=login_failed" in caplog.text
    assert client.get("/").status_code == 302


def test_unknown_user_is_refused(client):
    response = client.post("/login", data={"username": "' OR 1=1 --", "password": "x"})
    assert response.status_code == 401


def test_username_cannot_forge_a_log_line(client, caplog):
    with caplog.at_level(logging.INFO, logger="pfa"):
        client.post("/login", data={"username": "x\npfa-app event=login_success", "password": "x"})
    assert len(caplog.records) == 1
    assert "\n" not in caplog.records[0].getMessage()


def test_export_contains_every_employee(client):
    assert sign_in(client).status_code == 302
    lines = client.get("/export.csv").text.strip().splitlines()
    assert len(lines) == 1 + seed.EMPLOYEES


def test_logout_closes_the_session(client):
    sign_in(client)
    client.get("/logout")
    assert client.get("/").status_code == 302


def test_seeding_twice_keeps_the_same_data(client):
    seed.main()
    assert len(application.employees()) == seed.EMPLOYEES
