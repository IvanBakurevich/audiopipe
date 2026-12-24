import gradio as gr
from core.config import DEFAULT_CONTENT_DIR, PlaylistFolderPattern, TrackNamingPattern, YellowWaveAudioFormat
from core.utils import load_env_config, pick_folder
from core.yellowwave_client import YellowWaveConfig
from core.yellowwave_downloader import download_yellowwave_stream

TRACK_PATTERN_CHOICES = [
    ("001 - Исполнитель - Название", TrackNamingPattern.INDEX_ARTIST_TITLE),
    ("001 - Название", TrackNamingPattern.INDEX_TITLE),
    ("Исполнитель - Название", TrackNamingPattern.ARTIST_TITLE),
    ("Название", TrackNamingPattern.TITLE),
]

QUALITY_MODE_CHOICES = [
    ("Lossless (FLAC / AAC)", YellowWaveAudioFormat.LOSSLESS),
    ("MP3 (до 320 kbps)", YellowWaveAudioFormat.MP3),
]

FOLDER_PATTERN_CHOICES = [
    ("Название", PlaylistFolderPattern.TITLE),
    ("Название — Дата и время", PlaylistFolderPattern.TITLE_DATETIME),
    ("Дата и время — Название", PlaylistFolderPattern.DATETIME_TITLE),
]


def _run_gradio_yellowwave(
    url: str,
    save_dir: str,
    naming_pattern: str,
    token: str,
    api_base_url: str,
    web_base_url: str,
    client_header_name: str,
    client_header_value: str,
    sign_key: str,
):
    config = YellowWaveConfig(
        token=token or "",
        api_base_url=api_base_url or "",
        web_base_url=web_base_url or "",
        client_header_name=client_header_name or "",
        client_header_value=client_header_value or "",
        sign_key=sign_key or "",
    )
    yield from download_yellowwave_stream(
        url=url,
        config=config,
        output_dir=save_dir,
        naming_pattern=naming_pattern,
    )

def _toggle_secrets_visibility(show_secrets: bool):
    field_type = "text" if show_secrets else "password"
    return [gr.Textbox(type=field_type) for _ in range(6)]

def build_download_yellowwave_tab() -> None:
    env = load_env_config()

    with gr.Tab("Загрузка YellowWave"):
        # 1. Рабочая зона
        with gr.Group():
            url_input = gr.Textbox(
                label="Ссылка на плейлист или трек",
                placeholder="Вставьте URL плейлиста или трека..."
            )
            with gr.Row():
                save_dir_input = gr.Textbox(
                    label="Директория сохранения",
                    value=DEFAULT_CONTENT_DIR,
                    scale=5
                )
                btn_folder = gr.Button("📁 Выбрать папку", variant="secondary", scale=1)
                naming_dropdown = gr.Dropdown(
                choices=TRACK_PATTERN_CHOICES,
                value=TrackNamingPattern.INDEX_ARTIST_TITLE,
                label="Шаблон имени файла",
                scale=2
)

        btn_folder.click(fn=lambda: pick_folder() or gr.skip(), outputs=save_dir_input)

        # 2. Авторизация и настройки клиента (сетка 3x2 + переключатель видимости)
        with gr.Group():
            with gr.Row(equal_height=True):
                gr.Markdown("**Авторизация и настройки клиента**")
                show_secrets_cb = gr.Checkbox(label="Показать данные", value=False, scale=0)

            with gr.Row():
                token_input = gr.Textbox(
                    label="OAuth-токен",
                    value=env.get("YW_TOKEN", ""),
                    placeholder="Токен аккаунта...",
                    type="password"
                )
                api_url_input = gr.Textbox(
                    label="API Base URL",
                    value=env.get("YW_API_BASE_URL", ""),
                    placeholder="https://example.com",
                    type="password"
                )
                web_url_input = gr.Textbox(
                    label="Web Base URL",
                    value=env.get("YW_WEB_BASE_URL", ""),
                    placeholder="https://example.com",
                    type="password"
                )
            with gr.Row():
                header_name_input = gr.Textbox(
                    label="Client Header Name",
                    value=env.get("YW_CLIENT_HEADER_NAME", ""),
                    placeholder="X-Client-Header",
                    type="password"
                )
                header_val_input = gr.Textbox(
                    label="Client Header Value",
                    value=env.get("YW_CLIENT_HEADER_VALUE", ""),
                    placeholder="App/1.0",
                    type="password"
                )
                sign_key_input = gr.Textbox(
                    label="Sign Key",
                    value=env.get("YW_SIGN_KEY", ""),
                    placeholder="Секретный ключ...",
                    type="password"
                )

        secret_fields = [
            token_input,
            api_url_input,
            web_url_input,
            header_name_input,
            header_val_input,
            sign_key_input,
        ]
        show_secrets_cb.change(
            fn=_toggle_secrets_visibility,
            inputs=show_secrets_cb,
            outputs=secret_fields
        )

        with gr.Row(equal_height=True):
            dl_btn = gr.Button("Начать загрузку", variant="primary", size="lg", scale=3)
            stop_btn = gr.Button("⏹ Остановить", variant="stop", size="lg", scale=1)

        dl_output = gr.Textbox(
            label="Журнал выполнения",
            placeholder="Здесь будет отображаться статус выполнения...",
            lines=12,
            max_lines=25,
            interactive=False
        )

        dl_event = dl_btn.click(
            fn=_run_gradio_yellowwave,
            inputs=[
                url_input,
                save_dir_input,
                naming_dropdown,
                *secret_fields,
            ],
            outputs=dl_output
        )

        stop_btn.click(fn=None, inputs=None, outputs=None, cancels=[dl_event])
