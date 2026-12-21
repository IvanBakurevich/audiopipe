import gradio as gr
from ui.layout import create_app

if __name__ == "__main__":
    app = create_app()
    app.launch(inbrowser=True, theme=gr.themes.Glass())
