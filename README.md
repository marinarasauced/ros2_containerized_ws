# containerized workspace

![Ubuntu](https://img.shields.io/badge/Ubuntu-26.04-E95420?logo=ubuntu&logoColor=white)
![ROS 2](https://img.shields.io/badge/ROS_2-Lyrical-22314E?logo=ros&logoColor=white)
![CUDA](https://img.shields.io/badge/CUDA-13-76B900?logo=nvidia&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-yellow)

Reusable ROS 2 development container with CUDA C++ support.
One file `blueprint.yaml` lists the Python3 venvs, CMake libraries, and ROS 2 packages.
The `workspace` command builds only what has changed since the last compose run.

## License

This package is released under an [MIT license](LICENSE).

Authors: [Marina Nelson](https://github.com/marinarasauced) <br/>
Maintainer: Marina Nelson, marinarasauced@outlook.com

Parts of this package were developed with the assistance of Claude Opus 5.5 by Anthropic.
All AI contributions were reviewed, tested, and applied by the author.

## Contents

- [Requirements](#requirements)
- [Installation](#installation)
- [Usage](#usage)
- [Docs](#docs)

## Requirements

| Component | Version tested |
|---|---|
| Docker | 29.10.0, Compose 5.8.0 |
| NVIDIA Container Toolkit | 1.20.2 |
| NVIDIA driver | 580 or newer (CUDA 13) |
| GPU (required) | NVIDIA, x86_64 or Jetson AGX Orin |

All other dependencies (CUDA, ROS 2, CMake, Python) are in the image.

## Installation

Clone the repository.

```zsh
git clone https://github.com/marinarasauced/ros2_containerized_ws.git
cd ros2_containerized_ws/
```

The settings are in two files:

- `docker/.env` : image and compose settings (user, base image, ROS 2 distribution, command name). `CONTEXT` is the repository root relative to `docker/` (default `..`).
- `container.env` : environment variables inside the container (`ROS_DOMAIN_ID`, `DISPLAY`, ...). The container gets these values as written, also if the shell sets the same variables.

Build the image and run the container.
During each compose run, the container builds the workspace.

```zsh
cd docker/
docker compose build
docker compose run --rm dev
```

The default `blueprint.yaml` contains no venvs, libraries, or packages, so the no building will occur during this compose run.

## Usage

### Shell

Open a shell in the container.

```zsh
docker compose run --rm dev
```

The shell has ROS 2, the library install prefix, and the workspace overlay set up.
The command `workon` lists the venvs and running `workon <name>` activates a venv.
Running `deactivate` leaves the venv.

### Command name

The build command is `workspace` by default.
To change its name, set `COMMAND` in `docker/.env` and build the image again ; e.g., `COMMAND=banana`.
The image installs the command with that name, and the entrypoint, `doctor`, and the shell rc files use it.
Set `COMMAND_ARGS` in `container.env` to give arguments to `build` at each compose run ; e.g., `COMMAND_ARGS=--no-test`.

### workspace

The `workspace` command builds the steps whose inputs have changes since the last call.
The entrypoint runs `workspace build` during each compose up.

```zsh
workspace build
```

A step is one venv, one library build or test, or one package build or test.
A target is a step name or a name for all steps.

| Command | Effect |
|---|---|
| `workspace` | prints the help |
| `workspace check` | checks `blueprint.yaml` only |
| `workspace build [<target> ...]` | builds the targets (default: all) and runs their tests ; a package also gets its venv |
| `workspace build --progressive <target>` | also runs all upstream steps |
| `workspace build --force <target>` | runs the target also if its inputs did not change |
| `workspace build --smoke` | prints which steps run, and runs none |
| `workspace build --no-test` | skips the test steps |
| `workspace test [<target> ...]` | runs only the test steps ; `--progressive` also builds the upstream steps |
| `workspace list [<target> ...]` | prints the steps, their state (ok or stale), and their upstream steps |
| `workspace list --targets [<target> ...]` | prints the targets, their kind, folder, and steps |
| `workspace clean <target> ...` | removes the build output and the stamps of the targets |
| `workspace clean --libraries --venvs --packages` | removes one or more groups of targets |
| `workspace clean --all` | removes all targets |
| `workspace print` | prints the shell lines that set up the environment (bash and zsh) |

Without a subcommand, `workspace` prints the help.
Options such as `-f <blueprint>` come after the subcommand.

Set `COLORED=0` to print without colors.

### doctor

The `doctor` command checks that the CUDA toolkit of the image runs on the driver of the host.

```zsh
docker compose run --rm dev doctor
```

It prints the OS and toolchain versions, compiles and runs a small kernel, prints the driver and image CUDA versions, and then checks `blueprint.yaml`.
The status `OK` means that the image works on the host.

## Blueprint

The `blueprint.yaml` file is the only build configuration.
Relative paths are relative to the file itself.
Environment variables expand in paths, arguments, and `env` values ; i.e., `${CUDA_ARCHITECTURES}`.
An unknown key raises an error.


```yaml
version: 1

defaults:
  cmake:
    args: [-DBUILD_SHARED_LIBS=ON, "-DCMAKE_CUDA_ARCHITECTURES=${CUDA_ARCHITECTURES}"]

venvs:
  my_venv:
    requirements:
      - ros2_ws/src/my_py_pkg/requirements.txt

libraries:
  - name: my_lib
    path: libraries/my_lib
    test: true

packages:
  - path: ros2_ws/src/my_cpp_pkg
    depends: [my_lib]
  - path: ros2_ws/src/my_py_pkg
    venv: my_venv
    depends: []
```

### paths

| Key | Default | Meaning |
|---|---|---|
| `library_build` | `.libraries/build` | one CMake build folder for each library |
| `library_install` | `.libraries/install` | common install prefix of all libraries |
| `workspace` | `ros2_ws` | ROS 2 workspace |
| `venvs` | `$WORKON_HOME` | folder of the venvs |

These folders are volumes in `docker/compose.yaml`.

### defaults

| Key | Default | Meaning |
|---|---|---|
| `jobs` | all CPUs | parallel jobs for CMake and colcon |
| `cmake.generator` | `Ninja` | CMake generator of the libraries |
| `cmake.build_type` | `Release` | build type of the libraries and the CMake packages |
| `cmake.args` | `[]` | CMake arguments for all libraries |
| `colcon.symlink_install` | `true` | `colcon build --symlink-install` |
| `colcon.args` | `[]` | colcon arguments for all packages |
| `colcon.cmake_args` | `[]` | CMake arguments for all CMake packages |

### venvs

Each venv is made with `mkvirtualenv`.
Its requirement files are installed in order and then its `pip` specs are installed.
Each package keeps its own `requirements.txt` file.

| Key | Default | Meaning |
|---|---|---|
| `requirements` | `[]` | requirement files, installed with `pip install -r` |
| `pip` | `[]` | extra pip specs |
| `system_site_packages` | `true` | the venv sees the apt Python modules |
| `python` | `/usr/bin/python3` | base interpreter |

A venv with `system_site_packages: false` cannot see apt modules that `rclpy` imports unless they are explicitly listed in `requirements.txt` of that package.

### libraries

CMake libraries are built in list order and install into a common prefix.

| Key | Default | Meaning |
|---|---|---|
| `name`, `path` | necessary | folder with a `CMakeLists.txt` |
| `depends` | `[]` | libraries listed earlier ; a change in one rebuilds this library |
| `build_type`, `generator` | from `defaults` | |
| `cmake_args` | `[]` | added to `defaults.cmake.args` |
| `env` | `{}` | environment variables for the build |
| `test`, `test_args` | `false`, `[]` | runs `ctest` after the build |
| `skip` | `false` | stays in the list, and does not build |

### packages

ROS 2 packages are build in dependency sequentially.
A package that is not listed is not build.

| Key | Default | Meaning |
|---|---|---|
| `path` | necessary | folder with a `package.xml` |
| `name` | from `package.xml` | if set, it must be the same as in `package.xml` |
| `venv` | none | venv for the build and for the entry points ; none : system Python |
| `depends` | all libraries | libraries or packages listed earlier ; a change in one rebuilds this package |
| `cmake_args` | `[]` | for `ament_cmake` and `cmake` packages only |
| `colcon_args` | `[]` | added to `defaults.colcon.args` |
| `env` | `{}` | environment variables for the build |
| `test` | `false` | runs `colcon test` after the build |
| `skip` | `false` | stays in the list, and does not build |

A `package.xml` dependency on a listed package must be listed earlier.
