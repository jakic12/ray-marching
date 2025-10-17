import datetime
from math import log10
from cv2 import log
import numpy as np
import moderngl
from PIL import Image
from tqdm import tqdm
import os
from make_mp4 import make_mp4
from main import prepare_rendering_context, render_large_image


if __name__ == "__main__":
    # Load the GLSL shader code from 'waves.glsl'
    with open("random-cool-shaders/fractal.glsl", "r") as f:
        shader_source = f.read()

    width = 3840  # 10000
    height = 2160  # width * 9 // 16
    tile_height = 50

    ctx, prog, vao, fbo = prepare_rendering_context(
        tile_height, tile_height, shader_source
    )

    animate = True
    animate_range = [117.0, 117.5]
    steps = 600

    def render_step(t, file_name):
        prog["iTime"].value = t
        data = render_large_image(ctx, prog, vao, width, height, tile_height, True)
        img = Image.fromarray(data)
        img = img.transpose(Image.FLIP_TOP_BOTTOM)
        img.save(f"outputs/{file_name}.png")

    start_unix = datetime.datetime.now().timestamp()
    out_folder = f"output_{width}x{height}_{int(start_unix)}"

    zero_pad = len(str(steps))

    if animate:
        os.makedirs("outputs", exist_ok=True)
        os.makedirs(f"outputs/{out_folder}", exist_ok=True)
        times = np.linspace(animate_range[0], animate_range[1], steps)
        for i, t in enumerate(tqdm(times)):
            render_step(
                t, f"{out_folder}/frame_{"0"*(zero_pad - len(str(i)))}{i}_t{t:.3f}"
            )

        make_mp4(f"outputs/{out_folder}", f"outputs/{out_folder}/out.mp4", 60)

    else:
        render_step(108.30, f"output_{width}x{height}_{int(start_unix)}")
