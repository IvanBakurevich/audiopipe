import gradio as gr
from core.config import DEFAULT_CONTENT_DIR, TARGET_FORMATS
from core.utils import pick_folder
from core.enumerator import format_track_numbers, undo_last_renaming

def build_rename_tab() -> None:
    filter_choices = ["ВСЕ АУДИО", "ВСЕ МЕДИА (АУДИО + ВИДЕО)"] + TARGET_FORMATS

    with gr.Tab("Нумерация треков"):
        with gr.Group():
            with gr.Row(equal_height=True):
                enum_folder_input = gr.Textbox(
                    label="Исходная директория",
                    value=DEFAULT_CONTENT_DIR,
                    scale=5
                )
                btn_folder = gr.Button("📁 Выбрать папку", variant="secondary", scale=1)

        btn_folder.click(fn=lambda: pick_folder() or gr.skip(), outputs=enum_folder_input)

        with gr.Group():
            with gr.Row(equal_height=True):
                filter_dropdown = gr.Dropdown(
                    choices=filter_choices,
                    value="ВСЕ АУДИО",
                    label="Фильтр файлов",
                    info="Какие расширения включать в нумерацию",
                    scale=2
                )
                postfix_input = gr.Textbox(
                    label="Суффикс новой директории",
                    value="_ENUMERATED",
                    info="Добавляется к имени папки при создании копии",
                    scale=2
                )
            with gr.Row(equal_height=True):
                save_current_cb = gr.Checkbox(
                    label="Сохранять в исходную директорию",
                    value=False,
                    info="Переименовать файлы на месте (создаст точку отката)"
                )
                dry_run_cb = gr.Checkbox(
                    label="Предпросмотр (Dry Run)",
                    value=False,
                    info="Показать итоговый порядок в журнале без изменения файлов"
                )

        with gr.Row(equal_height=True):
            enum_btn = gr.Button("Отсортировать и пронумеровать", variant="primary", size="lg", scale=3)
            undo_btn = gr.Button("↩️ Откатить", variant="secondary", size="lg", scale=1)

        enum_output = gr.Textbox(
            label="Журнал выполнения",
            placeholder="Здесь появится список отформатированных треков...",
            lines=14,
            max_lines=30,
            interactive=False
        )

        enum_btn.click(
            fn=format_track_numbers,
            inputs=[enum_folder_input, filter_dropdown, postfix_input, save_current_cb, dry_run_cb],
            outputs=enum_output
        )

        undo_btn.click(
            fn=undo_last_renaming,
            inputs=enum_folder_input,
            outputs=enum_output
        )
