import gradio as gr
from core.config import DEFAULT_CONTENT_DIR
from core.utils import pick_file, pick_folder
from core.converter import convert_media_stream


def build_convert_tab() -> None:
    with gr.Tab("Конвертация медиа"):
        with gr.Group():
            with gr.Row(equal_height=True):
                path_input = gr.Textbox(
                    label="Исходный файл или директория",
                    placeholder="Укажите путь или выберите объект через Finder...",
                    value=DEFAULT_CONTENT_DIR,
                    scale=5
                )
                btn_file = gr.Button("📄 Выбрать файл", variant="secondary", scale=1)
                btn_folder = gr.Button("📁 Выбрать папку", variant="secondary", scale=1)

        btn_file.click(fn=lambda: pick_file() or gr.skip(), outputs=path_input)
        btn_folder.click(fn=lambda: pick_folder() or gr.skip(), outputs=path_input)

        with gr.Group():
            with gr.Row(equal_height=True):
                format_dropdown = gr.Dropdown(
                    choices=["MP3", "M4A", "WAV", "FLAC"],
                    value="MP3",
                    label="Целевой формат",
                    info="Кодек и контейнер итоговых файлов",
                    scale=2
                )
                postfix_input = gr.Textbox(
                    label="Суффикс новой директории",
                    value="_FORMATTED",
                    info="Добавляется к имени папки при создании копии",
                    scale=2
                )
                save_current_cb = gr.Checkbox(
                    label="Сохранять в исходную директорию",
                    value=False,
                    info="Отключите, чтобы создать отдельную папку",
                    scale=2
                )

        run_btn = gr.Button("Начать конвертацию", variant="primary", size="lg")
        log_output = gr.Textbox(
            label="Журнал выполнения",
            placeholder="Здесь будет отображаться статус обработки файлов...",
            lines=14,
            max_lines=25,
            interactive=False
        )

        run_btn.click(
            fn=convert_media_stream,
            inputs=[path_input, format_dropdown, postfix_input, save_current_cb],
            outputs=log_output
        )
