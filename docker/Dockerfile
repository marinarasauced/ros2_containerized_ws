# syntax=docker/dockerfile:1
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

RUN --mount=type=bind,source=apt.txt,target=/tmp/apt.txt \
    packages=$(sed -e 's/#.*//' /tmp/apt.txt | xargs); \
    if [ -n "${packages}" ]; then \
        apt-get update \
     && apt-get install -y --no-install-recommends ${packages} \
     && rm -rf /var/lib/apt/lists/*; \
    fi

ARG UID=1000
ARG GID=1000
ARG USERNAME=dev
ARG COMMAND=workspace

RUN if getent passwd ${UID} > /dev/null; then userdel -r "$(getent passwd ${UID} | cut -d: -f1)" 2>/dev/null || true; fi \
 && (groupadd -g ${GID} ${USERNAME} 2>/dev/null || true) \
 && useradd -m -d /home/${USERNAME} -u ${UID} -g ${GID} -s /bin/zsh ${USERNAME} \
 && echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/${USERNAME} \
 && chmod 0440 /etc/sudoers.d/${USERNAME}

ENV ROS_DISTRO=${ROS_DISTRO}
ENV USERNAME=${USERNAME}
ENV COMMAND=${COMMAND}
ENV BLUEPRINT=/home/${USERNAME}/blueprint.yaml
ENV PIP_CACHE_DIR=/home/${USERNAME}/.cache/pip
ENV PIP_DISABLE_PIP_VERSION_CHECK=1
ENV VIRTUALENVWRAPPER_PYTHON=/usr/bin/python3
ENV WORKON_HOME=/home/${USERNAME}/.virtualenvs
ENV CUDA_ARCHITECTURES=native
ENV CUDA_HOME=/usr/local/cuda
ENV PATH=/usr/local/cuda/bin:${PATH}

RUN printf '%s\n' "eval \"\$(${COMMAND} print 2>/dev/null)\"" >> /etc/bash.bashrc \
 && mkdir -p /etc/zsh \
 && printf '%s\n' \
        "eval \"\$(${COMMAND} print 2>/dev/null)\"" \
        "export HISTFILE=/home/${USERNAME}/.cache/shell/.zsh_history HISTSIZE=100000 SAVEHIST=100000" \
        'setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS' \
        >> /etc/zsh/zshrc

ARG OMZ_REF=master
ARG OMZ_THEME=robbyrussell
ARG OMZ_PLUGINS="git colored-man-pages"

USER ${USERNAME}
RUN git clone --depth 1 --branch ${OMZ_REF} https://github.com/ohmyzsh/ohmyzsh.git /home/${USERNAME}/.oh-my-zsh \
 && cp /home/${USERNAME}/.oh-my-zsh/templates/zshrc.zsh-template /home/${USERNAME}/.zshrc \
 && sed -i \
        -e "s|^ZSH_THEME=.*|ZSH_THEME=\"${OMZ_THEME}\"|" \
        -e "s|^plugins=.*|plugins=(${OMZ_PLUGINS})|" \
        -e "s|^# zstyle ':omz:update' mode disabled|zstyle ':omz:update' mode disabled|" \
        /home/${USERNAME}/.zshrc \
 && echo 'skip_global_compinit=1' > /home/${USERNAME}/.zshenv
USER root

COPY --chmod=0755 bin/ /usr/local/bin/
RUN if [ "${COMMAND}" != workspace ]; then mv /usr/local/bin/workspace "/usr/local/bin/${COMMAND}"; fi

WORKDIR /home/${USERNAME}
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["--blueprint", "zsh", "-i"]
