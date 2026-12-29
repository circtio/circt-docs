# Contributing to the CIRCT documentation

Write user-facing content in [docs/public](../public/index.md). Edit guides for a specific task and [reference pages](../public/reference/index.md) for API signatures, supported modes, register maps, timing and limitations. Link the two so readers can move from a working example to its contract. Keep the [earlier manual paths](./coverage.md#manual-sections) as link indexes for existing bookmarks.

## Contributor material

| Topic | Procedure |
| --- | --- |
| Setup, integration and CI | [Reference checkouts, test levels and release checks](./verification.md) |
| Package, native and browser builds | [Workspace Rake tasks](./verification.md#rake-tasks) |
| Source layout and shared assets | [Repository hygiene](./repository-hygiene.md) |
| Simulator and desktop | [Build, test and package the web applications](./tools-web.md) |
| Performance | [Reproduce the measurements](./tools-benchmarks.md) |
| Game Boy | [Reference HDL import and parity](./boards-game-boy.md) |
| RISC-V | [Kernel sources and build procedures](./boards-risc-v.md) |
| Language integrations | [Experimental clients, emitter and conformance tests](./experimental-frontends.md) |
| Design history | [Archived Chisel comparison](./chisel-review.md) |
| Existing links | [Manual sections, published paths and example redirects](./coverage.md) |

## Editing a public page

- Give the file a YAML `title` and, where helpful, a short `tags` list. Begin with what the hardware or tool does. Quartz renders the title as the page heading.
- Use relative links with explicit filenames, such as `../reference/compiler.md#inputs`. Link to `index.md` for a folder. Both GitHub and the rendered site use the same Markdown. Keep existing heading text stable for incoming bookmarks.
- For source links, use the owning repository's `blob/main/` or `tree/main/` path. Avoid the workspace's convenience symlinks. The site substitutes the tested commit from the workspace before publishing.
- Use Ruby for executable design examples. Keep contributor procedures and experimental language examples here. Reference the live implementation and identify constraints on inputs, memory, clocks and resets.
- Every public `ruby` code fence runs as a separate file. Blocks in one page share a temporary directory. Put a comment such as `# register.rb` on the first line to save a file for a later block. By default the site uses stock Ruby with the minimal runtime. Place `<!-- test:compiled -->` or `<!-- test:native -->` immediately before a fence that needs the compiler or native simulator.
- Use existing [widget IDs and checkpoints](../public/tools/embedding.md#circuit-catalog) for interactive examples. The website provides the embed runtime and the books.

## Publishing the guides

1. Check the source locally with `ruby --disable-gems test/links.rb`. From the [workspace](https://github.com/circtio/circt-workspace) run `ruby packages/circt-docs/test/links.rb .` to include other repositories and source line ranges. Supply the website checkout as a second argument to check that repository too, for example `ruby packages/circt-docs/test/links.rb . ../circt-io`.
2. With the website checkout beside the initialized workspace, install the renderer with `(cd quartz && npm ci)` in `circt-io`. Follow its README for the simulator build. Preview edited docs with `node site/build.mjs --docs-working-tree` and `node site/serve.mjs`. Run `ruby site/test-docs.rb --native` after building the extensions. The preview option is local only.
3. Publish a commit here. In `circt-workspace` update the `packages/circt-docs` gitlink, run `bundle exec rake packages:verify` and publish that workspace revision.
4. In `circt-io` set `site/workspace.rev` to the full workspace commit ID. Run `node site/build.mjs` with a clean, matching documentation checkout. Check links, search, examples, widgets and accessibility with the site's test commands. Publish the site and verify the affected URLs on [circt.io](https://circt.io/docs/).

Only `docs/public` enters the renderer. The old GitHub paths, contributor procedures, development screenshots and this index stay in this repository. A previous site revision identifies its matching workspace and docs commits if a release needs to be rolled back.
