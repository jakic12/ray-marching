import time
import os
import moderngl
import numpy as np
from watchdog.observers import Observer
from watchdog.events import FileSystemEventHandler
import cv2
from PIL import Image

vertex_shader_source = """
#version 330
in vec2 in_vert;
out vec2 uv;
void main() {
    uv = in_vert * 0.5 + 0.5;
    gl_Position = vec4(in_vert, 0.0, 1.0);
}
"""


def prepare_rendering_context(width, height, frag_shader_source):
    # Vertex shader (simple fullscreen quad)

    # Create ModernGL context
    ctx = moderngl.create_standalone_context()

    # Create fullscreen quad
    vertices = np.array(
        [
            -1.0,
            -1.0,
            1.0,
            -1.0,
            -1.0,
            1.0,
            -1.0,
            1.0,
            1.0,
            -1.0,
            1.0,
            1.0,
        ],
        dtype="f4",
    )
    vbo = ctx.buffer(vertices.tobytes())
    vao_content = [(vbo, "2f", "in_vert")]
    prog = ctx.program(
        vertex_shader=vertex_shader_source, fragment_shader=frag_shader_source
    )
    vao = ctx.vertex_array(prog, vao_content)

    if ctx.info["GL_MAX_TEXTURE_SIZE"] < max(width, height):
        raise ValueError(
            f"Requested resolution exceeds maximum texture size. (Max: {ctx.info['GL_MAX_TEXTURE_SIZE']}, Requested: {max(width, height)})"
        )
    fbo = ctx.simple_framebuffer((width, height))
    fbo.use()
    ctx.clear(0.0, 0.0, 0.0, 1.0)

    # Set uniforms if needed (e.g., time, resolution)
    if "iResolution" in prog:
        prog["iResolution"].value = (width, height)
    if "iTime" in prog:
        prog["iTime"].value = 0.0  # You can animate this

    return ctx, prog, vao, fbo


if __name__ == "__main__":

    shader_file = "random-cool-shaders/waves.glsl"
    folder_to_watch = os.path.dirname(shader_file)

    with open(shader_file, "r") as f:
        shader_source = f.read()

    ctx, prog, vao, fbo = prepare_rendering_context(1920, 1200, shader_source)
    pointers = {"ctx": ctx, "prog": prog, "vao": vao, "fbo": fbo}

    class FileChangeHandler(FileSystemEventHandler):
        def __init__(self, file_path):
            self.file_path = os.path.abspath(file_path)

        def on_modified(self, event):
            # Compare absolute paths
            if os.path.abspath(event.src_path) == self.file_path:
                print(f"{self.file_path} was modified. Rereading...")
                with open(self.file_path, "r") as f:
                    content = f.read()

                # Step 1: compile the new program
                try:
                    new_prog = pointers["ctx"].program(
                        vertex_shader=vertex_shader_source, fragment_shader=content
                    )
                except Exception as e:
                    print(f"Failed to compile shader: {e}")
                    return  # keep old program if compilation fails

                # Step 2: release old program and VAO
                pointers["vao"].release()
                pointers["prog"].release()

                # Step 3: create new VAO
                new_vao = pointers["ctx"].vertex_array(
                    new_prog,
                    [
                        (pointers["fbo"].color_attachments[0], "2f", "in_vert")
                    ],  # or original VBO
                )

                # Step 4: update pointers
                pointers["prog"] = new_prog
                pointers["vao"] = new_vao

    event_handler = FileChangeHandler(shader_file)
    observer = Observer()
    observer.schedule(event_handler, path=folder_to_watch, recursive=False)
    observer.start()

    anim_speed = 0.1

    # cv2.startWindowThread()
    # cv2.namedWindow("preview")

    try:
        while True:
            pointers["vao"].render()
            data = pointers["fbo"].read(components=3, alignment=1)
            img = Image.frombytes("RGB", pointers["fbo"].size, data)
            img = img.transpose(Image.FLIP_TOP_BOTTOM)
            cv2.imshow("preview", np.array(img)[:, :, ::-1])

            if cv2.waitKey(1) & 0xFF == ord("q"):
                raise KeyboardInterrupt

            if "iTime" in pointers["prog"]:
                print(f"iTime: {pointers['prog']['iTime'].value:.2f}")
                pointers["prog"]["iTime"].value += anim_speed
    except KeyboardInterrupt:
        observer.stop()
    observer.join()

    cv2.destroyAllWindows()
