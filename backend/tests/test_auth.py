import pytest
from httpx import AsyncClient


@pytest.mark.asyncio
async def test_health_check(client: AsyncClient):
    response = await client.get("/health")
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "healthy"
    assert "version" in data
    assert "environment" in data


@pytest.mark.asyncio
async def test_root(client: AsyncClient):
    response = await client.get("/")
    assert response.status_code == 200
    assert response.json()["name"] == "VAULT"


@pytest.mark.asyncio
async def test_signup_success(client: AsyncClient):
    response = await client.post("/api/v1/auth/signup", json={
        "email": "newuser@vault.dev",
        "username": "newuser",
        "password": "StrongP@ss1",
        "full_name": "New User",
    })
    assert response.status_code in (200, 201)
    data = response.json()
    assert "access_token" in data
    assert "refresh_token" in data
    assert data["token_type"] == "bearer"


@pytest.mark.asyncio
async def test_signup_duplicate_email(client: AsyncClient):
    await client.post("/api/v1/auth/signup", json={
        "email": "dup@vault.dev",
        "username": "user1",
        "password": "StrongP@ss1",
    })
    response = await client.post("/api/v1/auth/signup", json={
        "email": "dup@vault.dev",
        "username": "user2",
        "password": "StrongP@ss1",
    })
    assert response.status_code == 409


@pytest.mark.asyncio
async def test_signup_duplicate_username(client: AsyncClient):
    await client.post("/api/v1/auth/signup", json={
        "email": "a@vault.dev",
        "username": "sameuser",
        "password": "StrongP@ss1",
    })
    response = await client.post("/api/v1/auth/signup", json={
        "email": "b@vault.dev",
        "username": "sameuser",
        "password": "StrongP@ss1",
    })
    assert response.status_code == 409


@pytest.mark.asyncio
async def test_signup_weak_password(client: AsyncClient):
    response = await client.post("/api/v1/auth/signup", json={
        "email": "weak@vault.dev",
        "username": "weakuser",
        "password": "weak",
    })
    assert response.status_code == 422


@pytest.mark.asyncio
async def test_signup_invalid_email(client: AsyncClient):
    response = await client.post("/api/v1/auth/signup", json={
        "email": "not-an-email",
        "username": "testuser",
        "password": "StrongP@ss1",
    })
    assert response.status_code == 422


@pytest.mark.asyncio
async def test_login_success(client: AsyncClient):
    await client.post("/api/v1/auth/signup", json={
        "email": "login@vault.dev",
        "username": "loginuser",
        "password": "StrongP@ss1",
    })
    response = await client.post("/api/v1/auth/login", json={
        "email": "login@vault.dev",
        "password": "StrongP@ss1",
    })
    assert response.status_code == 200
    data = response.json()
    assert "access_token" in data
    assert "refresh_token" in data


@pytest.mark.asyncio
async def test_login_wrong_password(client: AsyncClient):
    await client.post("/api/v1/auth/signup", json={
        "email": "wrong@vault.dev",
        "username": "wronguser",
        "password": "StrongP@ss1",
    })
    response = await client.post("/api/v1/auth/login", json={
        "email": "wrong@vault.dev",
        "password": "WrongP@ss1",
    })
    assert response.status_code == 401


@pytest.mark.asyncio
async def test_login_nonexistent_user(client: AsyncClient):
    response = await client.post("/api/v1/auth/login", json={
        "email": "nonexistent@vault.dev",
        "password": "StrongP@ss1",
    })
    assert response.status_code == 401


@pytest.mark.asyncio
async def test_refresh_token(client: AsyncClient):
    signup = await client.post("/api/v1/auth/signup", json={
        "email": "refresh@vault.dev",
        "username": "refreshuser",
        "password": "StrongP@ss1",
    })
    refresh_token = signup.json()["refresh_token"]
    response = await client.post("/api/v1/auth/refresh", json={
        "refresh_token": refresh_token,
    })
    assert response.status_code == 200
    assert "access_token" in response.json()


@pytest.mark.asyncio
async def test_refresh_token_rotation(client: AsyncClient):
    signup = await client.post("/api/v1/auth/signup", json={
        "email": "rotate@vault.dev",
        "username": "rotateuser",
        "password": "StrongP@ss1",
    })
    old_refresh = signup.json()["refresh_token"]
    resp1 = await client.post("/api/v1/auth/refresh", json={"refresh_token": old_refresh})
    assert resp1.status_code == 200
    new_refresh = resp1.json()["refresh_token"]
    resp2 = await client.post("/api/v1/auth/refresh", json={"refresh_token": old_refresh})
    assert resp2.status_code == 401


@pytest.mark.asyncio
async def test_logout(client: AsyncClient):
    signup = await client.post("/api/v1/auth/signup", json={
        "email": "logout@vault.dev",
        "username": "logoutuser",
        "password": "StrongP@ss1",
    })
    refresh_token = signup.json()["refresh_token"]
    response = await client.post("/api/v1/auth/logout", json={
        "refresh_token": refresh_token,
    })
    assert response.status_code == 200
    resp2 = await client.post("/api/v1/auth/refresh", json={"refresh_token": refresh_token})
    assert resp2.status_code == 401


@pytest.mark.asyncio
async def test_forgot_password(client: AsyncClient):
    await client.post("/api/v1/auth/signup", json={
        "email": "forgot@vault.dev",
        "username": "forgotuser",
        "password": "StrongP@ss1",
    })
    response = await client.post("/api/v1/auth/forgot-password", json={
        "email": "forgot@vault.dev",
    })
    assert response.status_code == 200


@pytest.mark.asyncio
async def test_forgot_password_nonexistent_email(client: AsyncClient):
    response = await client.post("/api/v1/auth/forgot-password", json={
        "email": "ghost@vault.dev",
    })
    assert response.status_code == 200


@pytest.mark.asyncio
async def test_protected_route_without_token(client: AsyncClient):
    response = await client.get("/api/v1/users/me")
    assert response.status_code == 401


@pytest.mark.asyncio
async def test_protected_route_with_invalid_token(client: AsyncClient):
    response = await client.get(
        "/api/v1/users/me",
        headers={"Authorization": "Bearer invalid.token.here"},
    )
    assert response.status_code == 401
