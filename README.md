# workspace-templates

[![Fragment testbed](https://github.com/bndtools/workspace-templates/actions/workflows/testbed.yml/badge.svg?branch=master)](https://github.com/bndtools/workspace-templates/actions/workflows/testbed.yml)
[![bnd master fragment testbed](https://github.com/bndtools/workspace-templates/actions/workflows/bnd-master.yml/badge.svg?branch=master)](https://github.com/bndtools/workspace-templates/actions/workflows/bnd-master.yml)

Contains bnd workspace template fragments. 

## Template Fragments

When bndtools creates a new workspace, it will allow the user to check a number of _template fragments_. A template fragment is a folder somewher (either Github or addressed via a URL) with instsructions how to apply the content to a workspace. The [index.bnd](index.bnd) in this repository is the master file that is included by default by bndtools. We accept PRs for this file if you want to add your own templates. In this repository we manage a number of useful fragments like gradle, OSGi R8, common maven like setup, etc.

Learn more about [Template Fragments in bnd / bndtools](https://bnd.bndtools.org/chapters/620-template-fragments.html#template-fragments).

See [Eclipse Application Templates](eclipse-apps/README.md) for headless, SWT,
Eclipse 4 product, and SWTBot examples using the latest Eclipse Platform fragment.

See [Eclipse EPP Standalone Product Templates](eclipse-epp-products/README.md)
for standalone bndrun launches of the Eclipse IDE packages.

## Testing The Fragments

The [testbed](testbed/README.md) installs every fragment with the latest bnd
release and snapshot CLI into clean workspaces, builds, resolves and launches
the examples and writes a markdown report. It runs locally and in
[GitHub Actions](.github/workflows/testbed.yml).
The independent bnd master fragment testbed polls `bndtools/bnd` master every
15 minutes and tests newly detected revisions on Linux, Windows and macOS.
All builds and results stay in this repository; bnd CI is unaffected.
