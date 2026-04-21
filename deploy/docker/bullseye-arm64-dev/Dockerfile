# Debian 11 / bullseye matches the target board's userspace:
#   arm64, glibc 2.31, GCC/libstdc++ 10.2.1
#
# Build example:
#   docker build --platform linux/arm64 -t reachy-mini-bullseye-arm64-dev deploy/docker/bullseye-arm64-dev
#
# Run example:
#   docker run --rm -it --platform linux/arm64 -v "$PWD":/work -w /work reachy-mini-bullseye-arm64-dev
FROM arm64v8/debian:bullseye-20260406

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Keep Debian 11 package channels explicit. The target board also uses bullseye,
# bullseye-updates, and bullseye-security.
RUN set -eux; \
    printf '%s\n' \
      'deb http://deb.debian.org/debian bullseye main contrib non-free' \
      'deb http://deb.debian.org/debian bullseye-updates main contrib non-free' \
      'deb http://deb.debian.org/debian-security bullseye-security main contrib non-free' \
      > /etc/apt/sources.list

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      apt-transport-https \
      bash-completion \
      ca-certificates \
      curl \
      file \
      gnupg \
      less \
      locales \
      lsb-release \
      openssh-client \
      pkg-config \
      procps \
      rsync \
      sudo \
      tzdata \
      unzip \
      vim-tiny \
      wget \
      xz-utils \
      zip; \
    sed -i 's/^# *\(en_US.UTF-8 UTF-8\)/\1/' /etc/locale.gen; \
    locale-gen

# Native build toolchains and build systems.
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      autoconf \
      automake \
      binutils \
      build-essential \
      bison \
      ccache \
      clang \
      cmake \
      flex \
      g++ \
      gcc \
      gdb \
      gfortran \
      git \
      git-lfs \
      lld \
      lldb \
      make \
      meson \
      ninja-build \
      patch \
      patchelf \
      chrpath \
      libtool \
      m4 \
      nasm \
      yasm

# Debugging, tracing, packaging, and binary inspection helpers.
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      binutils-dev \
      bsdmainutils \
      cpio \
      debhelper \
      devscripts \
      dpkg-dev \
      fakeroot \
      gdbserver \
      lsof \
      pax-utils \
      qemu-user-static \
      strace \
      tcpdump \
      time \
      valgrind

# Common C/C++ development headers. These stay on Debian bullseye versions so
# binaries link against libraries compatible with the target board.
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      libasound2-dev \
      libavcodec-dev \
      libavdevice-dev \
      libavfilter-dev \
      libavformat-dev \
      libavutil-dev \
      libboost-all-dev \
      libbz2-dev \
      libcap-dev \
      libcurl4-openssl-dev \
      libdrm-dev \
      libegl1-mesa-dev \
      libelf-dev \
      libevdev-dev \
      libexpat1-dev \
      libffi-dev \
      libfontconfig1-dev \
      libfreetype6-dev \
      libgbm-dev \
      libgcrypt20-dev \
      libgles2-mesa-dev \
      libgl1-mesa-dev \
      libglib2.0-dev \
      libgmp-dev \
      libgstreamer1.0-dev \
      libgstreamer-plugins-base1.0-dev \
      libgtk-3-dev \
      libinput-dev \
      libjpeg-dev \
      liblzma-dev \
      libncurses-dev \
      libopencv-dev \
      libpcre2-dev \
      libpng-dev \
      libprotobuf-dev \
      libpulse-dev \
      libreadline-dev \
      libsqlite3-dev \
      libssl-dev \
      libswresample-dev \
      libswscale-dev \
      libsystemd-dev \
      libtiff-dev \
      libudev-dev \
      libusb-1.0-0-dev \
      libv4l-dev \
      libwayland-dev \
      libwebp-dev \
      libx11-dev \
      libx11-xcb-dev \
      libxcb1-dev \
      libxcursor-dev \
      libxext-dev \
      libxfixes-dev \
      libxi-dev \
      libxinerama-dev \
      libxkbcommon-dev \
      libxml2-dev \
      libxrandr-dev \
      libxrender-dev \
      libxtst-dev \
      linux-libc-dev \
      protobuf-compiler \
      uuid-dev \
      wayland-protocols \
      zlib1g-dev

# Media and hardware-adjacent user-space tools often needed when building or
# validating apps for embedded boards.
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      alsa-utils \
      ffmpeg \
      gstreamer1.0-alsa \
      gstreamer1.0-gl \
      gstreamer1.0-gtk3 \
      gstreamer1.0-libav \
      gstreamer1.0-plugins-bad \
      gstreamer1.0-plugins-base \
      gstreamer1.0-plugins-good \
      gstreamer1.0-plugins-ugly \
      gstreamer1.0-tools \
      mesa-utils \
      udev \
      usbutils \
      v4l-utils

# Scripting and higher-level language build stacks.
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      cargo \
      default-jdk \
      golang-go \
      nodejs \
      npm \
      python3 \
      python3-dev \
      python3-numpy \
      python3-opencv \
      python3-pip \
      python3-serial \
      python3-setuptools \
      python3-venv \
      python3-wheel \
      python3-yaml \
      rustc; \
    python3 -m pip install --no-cache-dir --upgrade pip setuptools wheel

# A non-root user keeps generated build artifacts easy to clean up when the
# container is used interactively with a bind-mounted workspace.
ARG USERNAME=builder
ARG USER_UID=1000
ARG USER_GID=1000

RUN set -eux; \
    groupadd --gid "${USER_GID}" "${USERNAME}"; \
    useradd --uid "${USER_UID}" --gid "${USER_GID}" --create-home --shell /bin/bash "${USERNAME}"; \
    printf '%s ALL=(ALL) NOPASSWD:ALL\n' "${USERNAME}" > "/etc/sudoers.d/${USERNAME}"; \
    chmod 0440 "/etc/sudoers.d/${USERNAME}"; \
    mkdir -p /work; \
    chown "${USERNAME}:${USERNAME}" /work

# Print the ABI-sensitive package versions at build time so image logs document
# what the resulting compiler environment targets.
RUN set -eux; \
    dpkg-query -W -f='${binary:Package}\t${Version}\n' \
      libc6 \
      libc6-dev \
      libstdc++6 \
      libgcc-s1 \
      gcc \
      g++ \
      zlib1g \
      libssl1.1 \
      libssl-dev \
      libcurl4 \
      libxml2 \
      libexpat1 \
      libsqlite3-0 \
      libpng16-16 \
      libjpeg62-turbo \
      cmake \
      pkg-config \
      python3 \
      | sort

RUN set -eux; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

USER ${USERNAME}
WORKDIR /work

CMD ["/bin/bash"]
