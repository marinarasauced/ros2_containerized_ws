# syntax=docker/dockerfile:1
# ROS 2 development image with CUDA C++ support.
# Project-specific configurations are defined outside of the image.
# All virtual environments, libraries, and ROS 2 packages are configured in build.yaml, and the `workspace` command builds them.
# Image-specific settings come from docker/.env.
ARG BASE_IMAGE=nvidia/cuda:13.4.1-devel-ubuntu26.04
FROM ${BASE_IMAGE}

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=en_US.UTF-8

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        cmake \
        curl \
        git \
        gnupg \
        locales \
        ninja-build \
        pkg-config \
        python3 \
        python3-pip \
        python3-venv \
        python3-yaml \
        sudo \
        tzdata \
        util-linux \
        zsh \
 && locale-gen en_US.UTF-8 \
 && rm -rf /var/lib/apt/lists/*

ARG VIRTUALENV_VERSION=21.3.0
ARG VIRTUALENVWRAPPER_VERSION=6.1.1

RUN pip install --no-cache-dir --break-system-packages \
        virtualenv==${VIRTUALENV_VERSION} \
        virtualenvwrapper==${VIRTUALENVWRAPPER_VERSION}

ARG ROS_DISTRO=lyrical
ARG ROS_META=ros-${ROS_DISTRO}-ros-base
ARG ROS_APT_SOURCE_VERSION=1.3.0
ARG ROS_CODENAME=

RUN CODENAME="${ROS_CODENAME}"; \
    if [ -z "${CODENAME}" ]; then . /etc/os-release; CODENAME="${UBUNTU_CODENAME:-${VERSION_CODENAME}}"; fi; \
    URL="https://github.com/ros-infrastructure/ros-apt-source/releases/download/${ROS_APT_SOURCE_VERSION}/ros2-apt-source_${ROS_APT_SOURCE_VERSION}.${CODENAME}_all.deb"; \
    curl -fsSL -o /tmp/ros2-apt-source.deb "${URL}" \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
        /tmp/ros2-apt-source.deb \
 && rm /tmp/ros2-apt-source.deb \
 && apt-get update \
 && apt-get install -y --no-install-recommends \
        ${ROS_META:=ros-${ROS_DISTRO}-ros-base} \
        ros-dev-tools \
 && (rosdep init || true) \
 && rm -rf /var/lib/apt/lists/*

ARG ROS_APT_EXTRA=
RUN if [ -n "${ROS_APT_EXTRA}" ]; then \
        apt-get update \
     && apt-get install -y --no-install-recommends ${ROS_APT_EXTRA} \
     && rm -rf /var/lib/apt/lists/*; \
    fi

ARG APT_EXTRA=
RUN if [ -n "${APT_EXTRA}" ]; then \
        apt-get update \
     && apt-get install -y --no-install-recommends ${APT_EXTRA} \
     && rm -rf /var/lib/apt/lists/*; \
    fi

ARG UID=1000
ARG GID=1000
ARG USERNAME=dev
ARG DEV_ROOT=/home/dev

RUN if getent passwd ${UID} > /dev/null; then userdel -r "$(getent passwd ${UID} | cut -d: -f1)" 2>/dev/null || true; fi \
 && (groupadd -g ${GID} ${USERNAME} 2>/dev/null || true) \
 && useradd -m -d ${DEV_ROOT} -u ${UID} -g ${GID} -s /bin/zsh ${USERNAME} \
 && echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/${USERNAME} \
 && chmod 0440 /etc/sudoers.d/${USERNAME}

ENV ROS_DISTRO=${ROS_DISTRO}
ENV USERNAME=${USERNAME}
ENV DEV_ROOT=${DEV_ROOT}
ENV BLUEPRINT=${DEV_ROOT}/blueprint.yaml
ENV PIP_CACHE_DIR=${DEV_ROOT}/.cache/pip
ENV PIP_DISABLE_PIP_VERSION_CHECK=1
ENV VIRTUALENVWRAPPER_PYTHON=/usr/bin/python3
ENV WORKON_HOME=${DEV_ROOT}/.virtualenvs
ENV CUDA_ARCHITECTURE=native
ENV CUDA_HOME=/usr/local/cuda
ENV PATH=/usr/local/cuda/bin:${PATH}

RUN printf '%s\n' 'eval "$(workspace --print-env bash 2>/dev/null)"' >> /etc/bash.bashrc \
 && mkdir -p /etc/zsh \
 && printf '%s\n' \
        'eval "$(workspace --print-env zsh 2>/dev/null)"' \
        "export HISTFILE=${DEV_ROOT}/.cache/shell/.zsh_history HISTSIZE=100000 SAVEHIST=100000" \
        'setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS' \
        >> /etc/zsh/zshrc

ARG OMZ_REF=master
ARG OMZ_THEME=robbyrussell
ARG OMZ_PLUGINS="git colored-man-pages"

USER ${USERNAME}
RUN git clone --depth 1 --branch ${OMZ_REF} https://github.com/ohmyzsh/ohmyzsh.git ${DEV_ROOT}/.oh-my-zsh \
 && cp ${DEV_ROOT}/.oh-my-zsh/templates/zshrc.zsh-template ${DEV_ROOT}/.zshrc \
 && sed -i \
        -e "s|^ZSH_THEME=.*|ZSH_THEME=\"${OMZ_THEME}\"|" \
        -e "s|^plugins=.*|plugins=(${OMZ_PLUGINS})|" \
        -e "s|^# zstyle ':omz:update' mode disabled|zstyle ':omz:update' mode disabled|" \
        ${DEV_ROOT}/.zshrc \
 && echo 'skip_global_compinit=1' > ${DEV_ROOT}/.zshenv
USER root

COPY --chmod=0755 bin/ /usr/local/bin/

WORKDIR ${DEV_ROOT}
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["--blueprint", "zsh", "-i"]
