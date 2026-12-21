import os
import gradio as gr
from core.config import ICON_PATH
from ui.tabs.download_youtube_tab import build_download_youtube_tab
from ui.tabs.download_yellowwave_tab import build_download_yellowwave_tab
from ui.tabs.convert_tab import build_convert_tab
from ui.tabs.rename_tab import build_rename_tab


def create_app() -> gr.Blocks:
    with gr.Blocks(title="AudioPipe") as app:
        with gr.Row(equal_height=True):
            if os.path.exists(ICON_PATH):
                gr.Image(
                    value=ICON_PATH,
                    width=48,
                    height=48,
                    show_label=False,
                    container=False,
                    interactive=False,
                    buttons=[],
                    scale=0
                )
            gr.Markdown(
                """
                # AudioPipe
                Модульный конвейер загрузки, конвертации и организации аудиотеки
                """
            )

        build_download_youtube_tab()
        build_download_yellowwave_tab()
        build_convert_tab()
        build_rename_tab()

    return app
