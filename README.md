# dx-template

Developer experience template for Node.js / TypeScript projects. One command to add git hooks, CI, project rules, and environment config to any repo.

## What you get

| File | Purpose |
|------|---------|
| `.husky/pre-commit` | Runs `lint-staged` on changed files before every commit |
| `.husky/pre-push` | Runs `tsc --noEmit` before every push |
| `.github/workflows/ci.yml` | GitHub Actions: type-check + build on push and PRs |
| `CLAUDE.md` | Project rules document (works with Claude Code and as team docs) |
| `.nvmrc` | Locks Node version for the team |
| `.editorconfig` | Consistent indentation, charset, line endings |
| `.lintstagedrc.mjs` | Lint-staged config (auto-detected from your tooling) |
| `.prettierrc` | Prettier config (optional) |
| `commitlint.config.mjs` | Conventional commits enforcement (optional) |

## Quick start

### New repo (from template)

1. Click **Use this template** on GitHub
2. Clone your new repo
3. Run `bash setup.sh`

### Existing repo (adoption)

```bash
curl -fsSL https://raw.githubusercontent.com/<org>/dx-template/main/setup.sh | bash
```

Or clone this repo and copy `setup.sh` into your project:

```bash
cp /path/to/dx-template/setup.sh ./setup.sh
bash setup.sh
```

## Framework support

The setup script auto-detects your framework from `package.json`:

| Framework | Detection | CI build command |
|-----------|-----------|-----------------|
| Next.js | `next` in dependencies | `npm run build` |
| Vite | `vite` in devDependencies | `npx vite build` |
| Expo | `expo` in dependencies | `npx expo export --platform web` |
| Plain Node | Fallback | `npm run build --if-present` |

## Flags

```
--non-interactive       Run with all defaults, no prompts
--skip-ci               Don't create GitHub Actions workflow
--skip-claude           Don't scaffold CLAUDE.md
--skip-prettier         Don't copy .prettierrc
--conventional-commits  Enable commit-msg hook with commitlint
```

## Monorepo support

- **Workspaces** (package.json `workspaces` field): Husky installed at root, lint-staged scoped by path
- **Loose** (multiple independent package.json files): Creates root package.json if missing, Husky at git root

## What's opinionated

- Husky 9 for git hooks
- `tsc --noEmit` on every push
- `.nvmrc` for Node version
- `.editorconfig` with 2-space indent, UTF-8, LF
- CI pipeline: checkout, setup-node, install, type-check, build

## What's configurable

- Prettier (only if already installed or opted in)
- Conventional commits (opt-in via `--conventional-commits`)
- Testing framework (none installed — bring your own)
- CSS / styling (untouched)
- Branch names (asked during setup)
