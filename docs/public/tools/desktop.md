---
title: "Desktop simulator"
tags:
  - tools
  - desktop
---

You can package the browser simulator as a desktop application, complete with its Ruby terminal. The application is built with [Electrobun](https://electrobun.dev/). This page is for people building the application from the workspace. To use the simulator without building anything, [open it in a browser](../simulation/browser-simulation.md).

<a id="prepare-a-development-build"></a>

## Build and run it

You need [Bun](https://bun.sh/), the [workspace dependencies](../installation/dev-environment.md) and an active Emscripten environment, which compiles the Ruby terminal. Run these commands from the workspace root.

```sh
bundle exec rake desktop:install
(cd web/desktop && bun run typecheck && bun run test)
(cd web && bun install --frozen-lockfile)
bundle exec rake web:mruby web:check
(cd web && bun run verify:bundle --desktop)
bundle exec rake desktop:dev
```

The last command opens the application, so it needs a graphical desktop. The others also work on a server.

Once the application is open, check these things:

- Open a board, pause it and step it once. The signal values should update.
- The schematic should draw.
- Click the board's display and type. The keyboard should reach the board.
- The Ruby terminal should start.

<a id="package-the-verified-build"></a>

## Create a package

| Task after `bundle exec rake` | Effect |
| --- | --- |
| `desktop:dev` | Copies a checked web build and opens the development application |
| `desktop:build` | Creates a development package |
| `desktop:release` | Creates a release package for your platform |
| `desktop:clean` | Deletes the desktop build files |

Before packaging, the build checks that all the simulator's files belong together: the terminal, background workers, WebAssembly programs, machine descriptions, Game Boy firmware and checkpoints. If something doesn't match, it rebuilds the web version and checks once more. If that also fails, fix the first problem it reports before trying again. Optional files such as operating system images may be missing without causing an error.

<a id="diagnose-a-version-mismatch"></a><a id="diagnose-a-mismatch"></a>

## Fix a version mismatch

If the application shows a different version from the one you tested, check two environment variables. `CIRCT_WEB_ROOT` tells the desktop build where to find the web project, and `CIRCT_WORKSPACE_ROOT` tells the web tools where to find the workspace. Then compare `web/dist` with the files that were copied into the application, and run `bun run verify:bundle --desktop` in `web` again.

If you host the simulator on your own website and the Ruby terminal doesn't start, the server is probably missing the headers that give the page cross-origin isolation. The development server sends these.

```text
Cross-Origin-Opener-Policy: same-origin
Cross-Origin-Embedder-Policy: require-corp
Cross-Origin-Resource-Policy: same-origin
```

**Reference** · [Web simulator reference](../reference/web-simulator.md)
