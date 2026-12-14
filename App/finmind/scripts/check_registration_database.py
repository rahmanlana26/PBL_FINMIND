"""Verify registration/login using the configured DB, then roll back test data."""
import sys
from pathlib import Path
from uuid import uuid4

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT.parents[2] / 'backend' / 'finmind-BE'))

from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import Session
import app.models
from app.database import engine, get_db
from app.models.user import User
from app.routers.auth import router
from app.security import verify_password

check_engine = create_engine(engine.url, connect_args={'connect_timeout': 10}) if engine.dialect.name == 'postgresql' else engine
email = f'finmind-check-{uuid4().hex}@example.com'
password = uuid4().hex
with check_engine.connect() as connection:
    transaction = connection.begin()
    def isolated_db():
        with Session(bind=connection, join_transaction_mode='create_savepoint') as session:
            yield session
    app = FastAPI()
    app.include_router(router)
    app.dependency_overrides[get_db] = isolated_db
    try:
        with TestClient(app) as client:
            response = client.post('/api/auth/register', json={'nama': 'FinMind Database Check', 'email': email, 'password': password})
            assert response.status_code == 201, f'Registration status: {response.status_code}'
            with Session(bind=connection, join_transaction_mode='create_savepoint') as session:
                user = session.scalar(select(User).where(User.email == email))
                assert user is not None and verify_password(password, user.password_hash)
            response = client.post('/api/auth/login', json={'email': email, 'password': password})
            assert response.status_code == 200, f'Login status: {response.status_code}'
            token = response.json()['access_token']
            assert client.get('/api/auth/me', headers={'Authorization': f'Bearer {token}'}).status_code == 200
    finally:
        transaction.rollback()
    with Session(bind=connection) as session:
        assert session.scalar(select(User).where(User.email == email)) is None
print('PASS: configured database registration, password hash, login, profile; test account rolled back.')
