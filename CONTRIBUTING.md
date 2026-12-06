# Contributing to Hyprism

Thanks for helping improve Hyprism. Start with the [development guide](docs/development.md) for setup and test commands, and the [architecture guide](docs/architecture.md) for how the shell is organized.

## Development workflow

Work on `dev` and open pull requests against `dev`. `main` contains reviewed release history. Before proposing a change, run:

```bash
make check
```

Keep each change focused. Describe the user-visible behavior and how you checked it. Include screenshots or a short recording for visual changes. Remove personal data, credentials, and tokens from logs and screenshots.

## Commit messages

Use the repository's conventional, lowercase commit format with a short imperative summary:

```text
feat(hub): add a compact network control
fix(theme): preserve opacity when resetting presets
docs: clarify the release process
test(lock): cover metadata without artwork
```

Common types are `feat`, `fix`, `docs`, `test`, `refactor`, `style`, and `chore`. Use a scope when it makes the change easier to identify. Release integration commits use `merge: <summary>`.

## Versions and releases

Stable versions use Git tags in the form `vX.Y.Z`. Hyprism is in the `0.x` series: additive features increment the minor number and reset the patch number; compatible fixes and documentation-only updates increment the patch number. The `0.x` series does not promise a stable compatibility contract. See [Releases and packaging](docs/maintenance.md) for the release and AUR workflow.

Do not bump a version in source files. The latest published GitHub Release is the stable version source used by the AUR publisher.

## Repository organization

| Path | Purpose |
| --- | --- |
| `config/` | User defaults, Hyprland Lua, Quickshell QML, application configuration, and theme templates |
| `scripts/` | CLI, system helpers, theme generation, and development tools |
| `themes/` | Login-screen themes and their assets |
| `wallpapers/` | Bundled wallpapers |
| `assets/` | Project images, screenshots, fonts, and demonstrations |
| `packages/`, `packaging/` | Runtime dependencies and AUR package recipes |
| `tests/` | Python `unittest` and QML tests |
| `docs/` | Documentation source used by GitHub and the website |
| `website/` | Astro documentation site and release archive |

See [Architecture](docs/architecture.md) for the full directory and runtime map.

## Implementation guidelines

- Edit source configuration and templates. Do not hand-edit generated theme files or generated runtime configuration.
- Keep user preferences in the existing `user.json` configuration model and use the project's atomic update paths.
- Extend existing QML components and services where behavior is shared. Keep system access in the established helper or service layer.
- Add or update tests for behavior changes. Prefer temporary configuration and fake commands over changing a developer's live settings in tests.
- Add user-facing strings to both English and Brazilian Portuguese catalogs, and run the localization checks.
- If a runtime dependency changes, update `packages/` and both stable and VCS AUR package metadata. Check installation and packaging paths when adding files.
- Put documentation in `docs/`, not in a duplicate website-only copy. Follow [Writing documentation](docs/writing-docs.md) for front matter and links.

## Pull requests

Keep the description focused on the motivation, implementation, and validation. Mention limitations or manual verification still needed. Link related issues when applicable. Never include credentials, private configuration, or unrelated generated output.
