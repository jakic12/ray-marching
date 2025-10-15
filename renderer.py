import datetime
from math import log10
from cv2 import log
import numpy as np
import moderngl
from PIL import Image
from tqdm import tqdm
import os
from make_mp4 import make_mp4
from main import prepare_rendering_context


if __name__ == "__main__":
    # Load the GLSL shader code from 'waves.glsl'
    with open("random-cool-shaders/waves.glsl", "r") as f:
        shader_source = f.read()

    width = 2000  # 16384
    height = width * 9 // 16

    ctx, prog, vao, fbo = prepare_rendering_context(width, height, shader_source)

    animate = False
    animate_range = [0.0, 10.0]
    steps = 1000

    def render_step(t, file_name):
        if "iTime" in prog:
            prog["iTime"].value = t

        vao.render()
        data = fbo.read(components=3, alignment=1)
        img = Image.frombytes("RGB", (width, height), data)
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
            render_step(t, f"{out_folder}/frame_{"0"*(zero_pad - len(str(i)))}{i}")

        make_mp4(f"outputs/{out_folder}", f"outputs/{out_folder}/out.mp4")

    else:
        render_step(6.5, f"output_{width}x{height}_{int(start_unix)}")
