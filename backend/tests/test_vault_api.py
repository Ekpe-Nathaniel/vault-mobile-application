import io
import pytest
from httpx import AsyncClient
from PIL import Image


def _make_test_image_bytes() -> bytes:
    img = Image.new("RGB", (200, 200), color=(100, 150, 200))
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    return buf.getvalue()


@pytest.mark.asyncio
async def test_create_vault_item(client: AsyncClient, auth_headers: dict):
    response = await client.post(
        "/api/v1/vault/",
        json={
            "title": "Test Item",
            "category": "note",
            "encrypted_payload": "encrypted-data-here",
        },
        headers=auth_headers,
    )
    assert response.status_code in (200, 201)
    data = response.json()
    assert data["title"] == "Test Item"
    assert data["category"] == "note"


@pytest.mark.asyncio
async def test_list_vault_items(client: AsyncClient, auth_headers: dict):
    for i in range(3):
        await client.post(
            "/api/v1/vault/",
            json={"title": f"Item {i}", "category": "chat", "encrypted_payload": "data"},
            headers=auth_headers,
        )
    response = await client.get("/api/v1/vault/", headers=auth_headers)
    assert response.status_code == 200
    data = response.json()
    assert data["total"] >= 3


@pytest.mark.asyncio
async def test_create_vault_item_unauthorized(client: AsyncClient):
    response = await client.post(
        "/api/v1/vault/",
        json={"title": "Item", "category": "note", "encrypted_payload": "data"},
    )
    assert response.status_code == 401


@pytest.mark.asyncio
async def test_embed_and_extract(client: AsyncClient, auth_headers: dict):
    image_bytes = _make_test_image_bytes()
    embed_response = await client.post(
        "/api/v1/vault/embed",
        data={"secret_data": "My secret message!", "encryption_key": "my-passphrase"},
        files={"cover_image": ("test.png", image_bytes, "image/png")},
        headers=auth_headers,
    )
    assert embed_response.status_code in (200, 201)
    embed_data = embed_response.json()
    assert embed_data["status"] == "success"
    assert embed_data["encryption_algorithm"] == "AES-256-GCM"

    with open(embed_data["file_path"], "rb") as f:
        stego_bytes = f.read()

    extract_response = await client.post(
        "/api/v1/vault/extract",
        data={"encryption_key": "my-passphrase"},
        files={"stego_image": ("stego.png", stego_bytes, "image/png")},
        headers=auth_headers,
    )
    assert extract_response.status_code == 200
    extract_data = extract_response.json()
    assert extract_data["secret_data"] == "My secret message!"


@pytest.mark.asyncio
async def test_extract_wrong_key(client: AsyncClient, auth_headers: dict):
    image_bytes = _make_test_image_bytes()
    embed_response = await client.post(
        "/api/v1/vault/embed",
        data={"secret_data": "secret", "encryption_key": "correct-key"},
        files={"cover_image": ("test.png", image_bytes, "image/png")},
        headers=auth_headers,
    )
    with open(embed_response.json()["file_path"], "rb") as f:
        stego_bytes = f.read()

    extract_response = await client.post(
        "/api/v1/vault/extract",
        data={"encryption_key": "wrong-key"},
        files={"stego_image": ("stego.png", stego_bytes, "image/png")},
        headers=auth_headers,
    )
    assert extract_response.status_code == 400


@pytest.mark.asyncio
async def test_capacity_check(client: AsyncClient, auth_headers: dict):
    image_bytes = _make_test_image_bytes()
    response = await client.post(
        "/api/v1/vault/capacity",
        files={"cover_image": ("test.png", image_bytes, "image/png")},
        headers=auth_headers,
    )
    assert response.status_code == 200
    data = response.json()
    assert data["max_payload_bytes"] > 0
