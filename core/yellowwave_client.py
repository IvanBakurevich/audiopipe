from dataclasses import dataclass
from typing import Optional
import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

@dataclass(frozen=True)
class YellowWaveConfig:
    token: str
    api_base_url: str
    web_base_url: str
    client_header_name: str
    client_header_value: str
    sign_key: str

class YellowWaveApiClient:
    """Легкий HTTP-клиент для работы с API стриминга поверх requests."""

    def __init__(
        self,
        config: YellowWaveConfig,
        timeout: int = 20,
        max_retries: int = 5,
    ):
        self.api_base_url = config.api_base_url.rstrip("/")
        self.timeout = timeout
        self.session = requests.Session()
        self.session.headers.update({
            "Authorization": f"OAuth {config.token.strip()}",
            config.client_header_name: config.client_header_value,
        })

        retry_strategy = Retry(
            total=max_retries,
            backoff_factor=1.0,
            status_forcelist=[429, 500, 502, 503, 504],
            allowed_methods=["GET", "POST"],
        )
        adapter = HTTPAdapter(max_retries=retry_strategy)
        self.session.mount("https://", adapter)
        self.session.mount("http://", adapter)

    def get_json(self, path: str, params: Optional[dict] = None) -> dict:
        url = f"{self.api_base_url}{path}"
        resp = self.session.get(url, params=params, timeout=self.timeout)
        resp.raise_for_status()
        payload = resp.json()
        return payload.get("result", payload) if isinstance(payload, dict) else {}

    def post_form_json(self, path: str, data: dict) -> list | dict:
        url = f"{self.api_base_url}{path}"
        resp = self.session.post(url, data=data, timeout=self.timeout)
        resp.raise_for_status()
        payload = resp.json()
        return payload.get("result", payload) if isinstance(payload, dict) else []

    def download_bytes(self, url: str) -> bytes:
        resp = self.session.get(url, timeout=self.timeout)
        resp.raise_for_status()
        return resp.content
