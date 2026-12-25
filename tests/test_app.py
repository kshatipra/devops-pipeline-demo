import pytest

from app.main import app


@pytest.fixture
def client():
    return app.test_client()


@pytest.mark.parametrize("celsius, fahrenheit", [(0, 32), (100, 212), (-40, -40), (36.6, 97.88)])
def test_conversion(client, celsius, fahrenheit):
    response = client.get(f"/fahrenheit?celsius={celsius}")
    assert response.json["fahrenheit"] == fahrenheit


@pytest.mark.parametrize("query", ["", "?celsius=", "?celsius=warm", "?celsius=nan", "?celsius=-300"])
def test_bad_input_gets_code_400(client, query):
    response = client.get("/fahrenheit" + query)
    assert response.status_code == 400
    assert "error" in response.json


def test_health_reports_the_version(client, monkeypatch):
    monkeypatch.setenv("APP_VERSION", "1.2")
    assert client.get("/health").json == {"status": "ok", "version": "1.2"}
