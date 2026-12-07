# starter-template-core-and-adapters

A starting point for Linux kernel drivers and userspace tests on Ubuntu x86-64.
Each tree has a core, adapters, and a composition root.

## Table of Contents

- [Requirements](#requirements)
- [Quick Start](#quick-start)
- [Kernel Version Mismatch](#kernel-version-mismatch)
- [Project Structure](#project-structure)

## Requirements

Install Git, the build tools, the Clang/LLVM toolkit, and headers matching your
running kernel:

```bash
sudo apt update
sudo apt install git build-essential clang clangd clang-tools llvm \
  clang-format clang-tidy "linux-headers-$(uname -r)"
```

Use an editor configured to run clangd for C files. See the
[clangd setup guide](https://clangd.llvm.org/installation) for editor integration.

## Quick Start

```bash
git clone https://github.com/LinuxKernelDevelopmentStudyGuides/starter-template.git starter-template-core-and-adapters
cd starter-template-core-and-adapters
make all
```

`make all` prepares clangd with the running kernel's headers and an absolute
include path for each tree. This lets source files use bare names such as
`#include "storage_port.h"` for headers in their own `core/include/` directory.

## Kernel Version Mismatch

After changing machines or upgrading your kernel, install the matching headers
and refresh the configuration from the project root. Rerun the updater after
moving the checkout to refresh the absolute include paths.

```bash
sudo apt install "linux-headers-$(uname -r)"
./update-kernal-version-clangd.sh
```

The updater detects the version with `uname -r`, checks that headers exist, and
saves `.clangd.bak` before replacing paths. It updates the marked include entries
in place on subsequent runs. `make all` invokes the same updater.

Restart your editor's clangd session afterward. In Neovim 0.12:

```vim
:lsp restart
```

If matching headers are unavailable, boot a kernel with installable headers and
repeat the steps above.

## Project Structure

`driver/` contains the kernel module. `userspace/` contains the test program.
Both follow the same layout.

```text
driver/ or userspace/
├── core/
│   ├── include/  # Core API and port interfaces
│   └── src/      # Core logic
├── adapters/     # Hardware or test implementations of the ports
└── main.c        # Composition root that wires the core and its adapters
```

When you add a module build in `driver/Kbuild`, use
`ccflags-y += -I$(src)/core/include` for the driver's core headers. For a test
built from the repository root, pass `-Iuserspace/core/include` to the userspace
compiler. `make all` configures the editor. Module and userspace build targets
belong to the project that uses the template.
