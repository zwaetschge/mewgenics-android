FROM ac-hostdev:1
USER root
RUN apt-get update && apt-get install -y --no-install-recommends libegl1-mesa-dev libgles2-mesa-dev libgbm-dev python3-pil && rm -rf /var/lib/apt/lists/*
# SDL3 host build (X11 backend, ALSA/Pulse audio) and frame capture
RUN apt-get update && apt-get install -y --no-install-recommends \
      libxext-dev libxrandr-dev libxi-dev libxcursor-dev libxss-dev libxfixes-dev libxtst-dev \
      libasound2-dev libpulse-dev libdrm-dev x11-utils imagemagick && rm -rf /var/lib/apt/lists/*
