import cv2
import os


def make_mp4(image_folder, video_name):
    images = sorted([img for img in os.listdir(image_folder) if img.endswith(".png")])
    frame = cv2.imread(os.path.join(image_folder, images[0]))
    height, width, layers = frame.shape

    fourcc = cv2.VideoWriter_fourcc(*"mp4v")  # or 'avc1' if supported
    fps = 30  # adjust FPS as needed
    video = cv2.VideoWriter(video_name, fourcc, fps, (width, height))

    for image in images:
        print(f"Adding {image} to video")
        video.write(cv2.imread(os.path.join(image_folder, image)))

    cv2.destroyAllWindows()
    video.release()
