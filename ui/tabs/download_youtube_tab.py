import os
import gradio as gr
from core.config import DEFAULT_CONTENT_DIR
from core.utils import pick_folder
from core.downloader import download_media


def build_download_youtube_tab() -> None:
    with gr.Tab("Загрузка Youtube"):
        with gr.Group():
            url_input = gr.Textbox(
                label="Ссылка или поисковый запрос",
                placeholder="Вставьте URL (YouTube / SoundCloud) или введите название"
            )
            with gr.Row(equal_height=True):
                save_dir_input = gr.Textbox(
                    label="Директория сохранения",
                    value=DEFAULT_CONTENT_DIR,
                    scale=5
                )
                btn_folder = gr.Button("📁 Выбрать папку", variant="secondary", scale=1)

        btn_folder.click(fn=lambda: pick_folder() or gr.skip(), outputs=save_dir_input)

        with gr.Group():
            mode_radio = gr.Radio(
                choices=[
                    "Только аудио (MP3, макс. качество)",
                    "Видео (MP4, макс. качество)",
                    "Плейлист целиком в MP3"
                ],
                value="Только аудио (MP3, макс. качество)",
                label="Режим загрузки"
            )

        dl_btn = gr.Button("Начать загрузку", variant="primary", size="lg")
        dl_output = gr.Textbox(
            label="Журнал выполнения",
            placeholder="Статус загрузки появится здесь...",
            lines=5,
            interactive=False
        )

        dl_btn.click(
            fn=download_media,
            inputs=[url_input, mode_radio, save_dir_input],
            outputs=dl_output
        )
