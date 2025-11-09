from app import app

def client():
    app.testing = True
    return app.test_client()

def test_health_ok():
    c = client()
    rv = c.get('/health')
    assert rv.status_code == 200
    assert rv.get_json()['status'] == 'ok'

def test_version_endpoint():
    c = client()
    rv = c.get('/version')
    assert rv.status_code == 200
    assert 'version' in rv.get_json()

def test_index_has_fields():
    c = client()
    rv = c.get('/')
    data = rv.get_json()
    assert 'app' in data and 'version' in data and 'message' in data

def test_bmi_valid():
    c = client()
    payload = {'weight': 80, 'height': 1.8}
    rv = c.post('/bmi', json=payload)
    assert rv.status_code == 200
    assert abs(rv.get_json()['bmi'] - 24.69) < 0.01

def test_bmi_invalid_height():
    c = client()
    payload = {'weight': 70, 'height': 0}
    rv = c.post('/bmi', json=payload)
    assert rv.status_code == 400