import math
import time
import os
import moderngl
import numpy as np
from tqdm import tqdm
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
    color_tex = ctx.texture((width, height), 4)
    depth_tex = ctx.depth_texture((width, height))
    fbo = ctx.framebuffer(color_attachments=[color_tex], depth_attachment=depth_tex)

    fbo.use()
    ctx.clear(0.0, 0.0, 0.0, 1.0)

    prog["iResolution"].value = (width, height)
    prog["iTime"].value = 0.0
    if "iOffset" in prog:
        prog["iOffset"].value = (0.0, 0.0)

    return ctx, prog, vao, fbo, color_tex, depth_tex


def render_large_image(
    ctx, prog, vao, total_width, total_height, tile_size=1024, use_tqdm=True
):
    cols = (total_width + tile_size - 1) // tile_size
    rows = (total_height + tile_size - 1) // tile_size

    full_image = np.zeros((total_height, total_width, 3), dtype=np.uint8)

    if use_tqdm:
        p_bar = tqdm(total=rows * cols, desc="Rendering tiles")

    for y in range(rows):
        for x in range(cols):
            # Compute current tile size (edge tiles may be smaller)
            w = min(tile_size, total_width - x * tile_size)
            h = min(tile_size, total_height - y * tile_size)

            # Create FBO for this tile
            color_tex = ctx.texture((w, h), 4)
            depth_tex = ctx.depth_texture((w, h))
            fbo = ctx.framebuffer(
                color_attachments=[color_tex], depth_attachment=depth_tex
            )

            fbo.use()
            ctx.clear(0.0, 0.0, 0.0, 1.0)

            # Update uniforms
            prog["iResolution"].value = (total_width, total_height)
            if "iOffset" in prog:
                prog["iOffset"].value = (x * tile_size, y * tile_size)
            # Add other uniforms as needed (e.g., camera, time, etc.)

            # Draw tile
            vao.render()

            # Read pixels from GPU
            color_data = np.frombuffer(color_tex.read(), dtype=np.uint8)
            color_data = color_data.reshape((h, w, 4))[:, :, :3]

            depth_data = np.frombuffer(depth_tex.read(), dtype=np.float32)
            depth_data = depth_data.reshape((h, w))

            print(f"min depth: {np.min(depth_data)}, max depth: {np.max(depth_data)}")

            cv2.imshow("depth", depth_data * 255)
            cv2.waitKey(1)

            # Copy into full buffer
            full_image[
                y * tile_size : y * tile_size + h, x * tile_size : x * tile_size + w
            ] = color_data

            if use_tqdm:
                p_bar.update(1)

    return full_image


if __name__ == "__main__":

    WIDTH = 1920
    HEIGHT = 1080
    TILE_HEIGHT = 2048

    shader_file = "random-cool-shaders/fractal.glsl"
    folder_to_watch = os.path.dirname(shader_file)

    with open(shader_file, "r") as f:
        shader_source = f.read()

    ctx, prog, vao, fbo, _, _ = prepare_rendering_context(
        TILE_HEIGHT, TILE_HEIGHT, shader_source
    )

    prog["iTime"].value = 0  # 68.2  # 117.0
    anim_speed = 0.005

    # cv2.startWindowThread()
    # cv2.namedWindow("preview")

    while True:
        data = render_large_image(ctx, prog, vao, WIDTH, HEIGHT, TILE_HEIGHT, False)
        img = Image.fromarray(data)
        img = img.transpose(Image.FLIP_TOP_BOTTOM)
        cv2.imshow("preview", np.array(img)[:, :, ::-1])

        if cv2.waitKey(1) & 0xFF == ord("q"):
            break

        print(f"iTime: {prog['iTime'].value:.2f}")
        prog["iTime"].value += anim_speed

    cv2.destroyAllWindows()
