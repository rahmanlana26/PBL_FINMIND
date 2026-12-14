"""Exercise backend auth handlers against an isolated SQLite database."""
import sys
from pathlib import Path

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

ROOT = Path(__file__).resolve().parents[1]
BACKEND = ROOT.parents[2] / 'backend' / 'finmind-BE'
sys.path.insert(0, str(BACKEND))

import app.models
from app.database import Base, get_db
from app.models.user import User
from app.security import verify_password
from app.routers import auth

@pytest.fixture
def setup():
    engine = create_engine('sqlite://', connect_args={'check_same_thread': False}, poolclass=StaticPool)
    Base.metadata.create_all(engine)
    sessions = sessionmaker(bind=engine)
    def get_test_db():
        with sessions() as session:
            yield session
    app = FastAPI()
    app.include_router(auth.router)
    app.dependency_overrides[get_db] = get_test_db
    with TestClient(app) as client:
        yield client, sessions
    engine.dispose()

def payload(**changes):
    return {'nama': ' Budi Santoso ', 'email': ' BUDI@example.com ', 'password': 'SandiBudi123', **changes}

def test_registration_persists_hash_and_can_login(setup):
    client, sessions = setup
    response = client.post('/api/auth/register', json=payload())
    assert response.status_code == 201, response.text
    user = response.json()
    assert user['email'] == 'budi@example.com'
    assert user['nama'] == 'Budi Santoso'
    assert user['role'] == 'mahasiswa'
    assert 'password' not in user and 'password_hash' not in user
    with sessions() as db:
        stored = db.query(User).one()
        assert stored.password_hash != 'SandiBudi123'
        assert verify_password('SandiBudi123', stored.password_hash)
    login = client.post('/api/auth/login', json={'email': 'BUDI@example.com', 'password': 'SandiBudi123'})
    assert login.status_code == 200, login.text
    token = login.json()['access_token']
    me = client.get('/api/auth/me', headers={'Authorization': f'Bearer {token}'})
    assert me.status_code == 200 and me.json()['id'] == user['id']

def test_duplicates_rejected_without_creating_extra_users(setup):
    client, sessions = setup
    assert client.post('/api/auth/register', json=payload(nim='123')).status_code == 201
    assert client.post('/api/auth/register', json=payload()).status_code == 409
    assert client.post('/api/auth/register', json=payload(email='other@example.com', nim='123')).status_code == 409
    with sessions() as db:
        assert db.query(User).count() == 1

@pytest.mark.parametrize('changes', [
    {'email': 'invalid'}, {'password': 'short'}, {'nama': '  '},
    {'password': '😀' * 20}, {'role': 'admin'}, {'nim': 'x' * 51},
])
def test_invalid_registration_does_not_persist(setup, changes):
    client, sessions = setup
    assert client.post('/api/auth/register', json=payload(**changes)).status_code == 422
    with sessions() as db:
        assert db.query(User).count() == 0
