# dx-template

A GitHub template repo that gives any Node.js / TypeScript project production-grade developer experience tooling in one command. Built for teams that want consistent git hooks, CI, project documentation, and environment config across every repo in the org.

---

## Table of contents

- [What you get](#what-you-get)
- [Getting started](#getting-started)
  - [Option A: New project from template](#option-a-new-project-from-template)
  - [Option B: Add to an existing project](#option-b-add-to-an-existing-project)
  - [Option C: Manual setup](#option-c-manual-setup)
- [How each tool works](#how-each-tool-works)
  - [Git hooks (Husky)](#git-hooks-husky)
  - [lint-staged](#lint-staged)
  - [GitHub Actions CI](#github-actions-ci)
  - [CLAUDE.md](#claudemd)
  - [Environment config](#environment-config)
  - [Conventional commits (optional)](#conventional-commits-optional)
- [Framework support](#framework-support)
- [Monorepo support](#monorepo-support)
- [Configuration flags](#configuration-flags)
- [Customizing after setup](#customizing-after-setup)
- [Rolling out to a team](#rolling-out-to-a-team)
- [Troubleshooting](#troubleshooting)
- [Philosophy](#philosophy)

---

## What you get

After running `setup.sh`, your project will have:

| File | What it does |
|------|-------------|
| `.husky/pre-commit` | Runs `lint-staged` on changed files before every commit — catches lint errors early without slowing you down |
| `.husky/pre-push` | Runs `tsc --noEmit` before every push — type errors never reach the remote |
| `.github/workflows/ci.yml` | GitHub Actions pipeline: type-check + build on every push and pull request |
| `CLAUDE.md` | Project rules document with framework-specific defaults. Works with [Claude Code](https://claude.ai/code) and doubles as team documentation |
| `.nvmrc` | Pins the Node.js version so every developer and CI runner uses the same one |
| `.editorconfig` | Standardizes indentation (2 spaces), charset (UTF-8), and line endings (LF) across all editors |
| `.lintstagedrc.mjs` | Configures which linters run on staged files — auto-detected from your existing tooling |
| `.prettierrc` | Prettier formatting rules (only created if Prettier is installed or you opt in) |
| `commitlint.config.mjs` | Enforces [Conventional Commits](https://www.conventionalcommits.org/) format (only if you pass `--conventional-commits`) |

---

## Getting started

### Prerequisites

- **Node.js 18+** (22 recommended)
- **Git** initialized in your project (`git init`)
- **npm**, **yarn**, or **pnpm** (auto-detected)

### Option A: New project from template

Use this when starting a brand new repo.

1. Go to [github.com/OutbuildHQ/dx-template](https://github.com/OutbuildHQ/dx-template)
2. Click the green **"Use this template"** button → **"Create a new repository"**
3. Name your repo, set visibility, and create it
4. Clone it locally:

```bash
git clone https://github.com/your-org/your-new-repo.git
cd your-new-repo
```

5. Run the setup script:

```bash
bash setup.sh
```

6. The script will ask you a couple of questions (default branch name, etc.) and then configure everything. You'll see output like:

```
info  Git root: /path/to/your-new-repo
info  Package manager: npm
info  Framework: nextjs
info  Installing DX dependencies...
done  Installed: husky lint-staged
done  Created .husky/pre-commit (lint-staged)
done  Created .husky/pre-push (tsc)
done  Created .lintstagedrc.mjs
done  Created .nvmrc (22)
done  Created .editorconfig
done  Created .github/workflows/ci.yml (nextjs, branch: main)
done  Created CLAUDE.md (Next.js (App Router))
done  Added engines to package.json

────────────────────────────────────────
dx-template setup complete
────────────────────────────────────────
```

7. Open `CLAUDE.md` and fill in your project description, design tokens, and any project-specific rules.
8. Commit and push:

```bash
git add -A
git commit -m "chore: configure DX tooling via dx-template"
git push
```

### Option B: Add to an existing project

Use this when you have a repo that's already been worked on and you want to add DX tooling retroactively.

**One-liner (downloads and runs the script directly):**

```bash
curl -fsSL https://raw.githubusercontent.com/OutbuildHQ/dx-template/main/setup.sh | bash
```

**Or, if you prefer to inspect the script first:**

```bash
curl -fsSL https://raw.githubusercontent.com/OutbuildHQ/dx-template/main/setup.sh -o setup.sh
cat setup.sh          # review it
bash setup.sh         # run it
rm setup.sh           # clean up — it's not needed after setup
```

**Or, run it from a local clone:**

```bash
git clone https://github.com/OutbuildHQ/dx-template.git /tmp/dx-template
bash /tmp/dx-template/setup.sh
```

The script will **not overwrite** any files that already exist. If you already have a `.nvmrc`, `.husky/pre-push`, or `CLAUDE.md`, it will skip those and tell you.

### Option C: Manual setup

If you'd rather set things up by hand, or need to understand each piece individually, see [ADOPTING.md](./ADOPTING.md) for a step-by-step walkthrough.

---

## How each tool works

### Git hooks (Husky)

[Husky](https://typicode.github.io/husky/) intercepts git commands and runs scripts before they complete. dx-template sets up two hooks:

**pre-commit** — runs before every `git commit`:
```
npx lint-staged
```
This only lints the files you've changed (staged files), not the entire codebase. Fast feedback without slowing your workflow.

**pre-push** — runs before every `git push`:
```
npx tsc --noEmit
```
Full TypeScript type-check. If there are type errors anywhere in the project, the push is blocked. This prevents broken code from reaching the remote repository.

**How it works for your team:** After anyone runs `npm install` (or `yarn`/`pnpm install`), the `prepare` script in `package.json` automatically runs `husky`, which sets up the git hooks. No manual setup required per developer.

**Bypassing hooks (when you really need to):**

```bash
git commit --no-verify -m "wip: quick save"
git push --no-verify
```

Use sparingly. If you need to bypass often, the hook is probably too strict — adjust it instead.

### lint-staged

[lint-staged](https://github.com/lint-staged/lint-staged) runs linters only on staged files. The config is in `.lintstagedrc.mjs`:

```js
export default {
  "*.{ts,tsx}": ["eslint --fix"],               // Auto-fix lint errors
  "*.{ts,tsx,json,md,css}": ["prettier --write"], // Auto-format (if Prettier is installed)
};
```

The setup script auto-detects what you have installed:
- **ESLint installed?** → adds `eslint --fix` rule
- **Prettier installed?** → adds `prettier --write` rule
- **Neither?** → creates a placeholder config

You can customize this file after setup. Common additions:

```js
export default {
  "*.{ts,tsx}": ["eslint --fix"],
  "*.{ts,tsx,json,md,css}": ["prettier --write"],
  "*.test.{ts,tsx}": ["vitest related --run"],    // Run related tests
};
```

### GitHub Actions CI

The CI workflow runs on every push to your main branch and on every pull request. It:

1. Checks out the code
2. Sets up Node.js (version read from `.nvmrc`)
3. Installs dependencies (`npm ci`)
4. Type-checks (`tsc --noEmit`)
5. Builds the project (framework-specific command)

The workflow file is at `.github/workflows/ci.yml`. The build command is auto-detected:

| Framework | Build command |
|-----------|--------------|
| Next.js | `npm run build` |
| Vite | `npx vite build` |
| Expo | `npx expo export --platform web` |
| Plain Node | `npm run build --if-present` |

**Customizing CI:** You can add steps after setup — common additions include running tests, deploying to preview environments, or uploading coverage reports.

### CLAUDE.md

`CLAUDE.md` is a project rules document that serves two purposes:

1. **For AI tools:** [Claude Code](https://claude.ai/code) reads this file automatically and follows the rules when generating or modifying code in your project. This means every AI-assisted change respects your architecture, naming conventions, and constraints.

2. **For your team:** It's a concise, always-up-to-date reference for how the project works. Unlike a wiki that goes stale, `CLAUDE.md` lives in the repo and gets reviewed in PRs.

The setup script generates framework-specific rules. For example, a Next.js project gets:

```markdown
## Hard Rules

### Next.js

- Use App Router for all new routes
- Wrap `useSearchParams()` in a `<Suspense>` boundary — builds fail without this
- Prefer Server Components; add `"use client"` only when state or browser APIs are needed
- Do not create `app/api/` routes unless this project explicitly serves as a backend
```

**After setup, you should fill in:**
- Project description (what this project does)
- Design tokens (colors, spacing, typography)
- Environment variables
- Any project-specific rules

### Environment config

**.nvmrc** — Pins your Node.js version. When developers use [nvm](https://github.com/nvm-sh/nvm), they can run `nvm use` in the project directory to switch to the correct version automatically. CI reads this file too, so local and CI environments always match.

**.editorconfig** — Standardizes editor behavior across VS Code, IntelliJ, Vim, and others. Most editors support it natively or via a plugin. Settings:

| Setting | Value |
|---------|-------|
| Indent style | Spaces |
| Indent size | 2 |
| Line endings | LF (Unix) |
| Charset | UTF-8 |
| Trailing whitespace | Trimmed (except Markdown) |
| Final newline | Always |

**engines in package.json** — The setup script adds `engines` constraints if they're missing:

```json
{
  "engines": {
    "node": ">=22.0.0",
    "npm": ">=10.0.0"
  }
}
```

This warns developers if they're using an incompatible Node version when they run `npm install`.

### Conventional commits (optional)

If you pass `--conventional-commits`, the setup script installs [commitlint](https://commitlint.js.org/) and adds a `commit-msg` hook that enforces the [Conventional Commits](https://www.conventionalcommits.org/) format:

```
feat: add user authentication
fix: resolve login redirect loop
chore: update dependencies
docs: add API reference
refactor: extract validation logic
```

This is useful for:
- Auto-generating changelogs
- Semantic versioning automation
- Consistent git history across the team

**Enable it during setup:**

```bash
bash setup.sh --conventional-commits
```

**Or add it later:**

```bash
npm install -D @commitlint/cli @commitlint/config-conventional
echo 'npx --no -- commitlint --edit "$1"' > .husky/commit-msg
```

---

## Framework support

The setup script reads your `package.json` and auto-detects your framework:

| Framework | How it's detected | What changes |
|-----------|-------------------|-------------|
| **Next.js** | `next` in `dependencies` | CI runs `npm run build`, CLAUDE.md includes App Router rules and `useSearchParams` Suspense requirement |
| **Vite** | `vite` in `devDependencies` | CI runs `npx vite build`, CLAUDE.md includes path alias and code splitting guidance |
| **Expo** | `expo` in `dependencies` | CI runs `npx expo export --platform web`, CLAUDE.md includes typed routes and platform testing rules |
| **React Native** | `react-native` without `expo` | Treated as Expo variant |
| **Plain Node** | None of the above | CI runs `npm run build --if-present`, CLAUDE.md includes ES modules and graceful shutdown guidance |

Detection checks `dependencies` and `devDependencies` in order. The first match wins.

---

## Monorepo support

The setup script detects two monorepo patterns:

### Workspaces-style

If your root `package.json` has a `workspaces` field (npm/yarn/pnpm workspaces):

```json
{
  "workspaces": ["packages/*", "apps/*"]
}
```

- Husky is installed at the root
- lint-staged runs from the root and scopes by file path
- CI workflow can use a matrix strategy for multiple packages

### Loose-style

If you have multiple `package.json` files at depth 1-2 without a `workspaces` field (e.g., `frontend/package.json`, `api/package.json`):

- The script creates a minimal root `package.json` if one doesn't exist
- Husky is installed at the git root
- You'll need to customize `.lintstagedrc.mjs` to scope linting per sub-project:

```js
export default {
  "frontend/**/*.{ts,tsx}": ["cd frontend && npx eslint --fix"],
  "api/**/*.ts": ["cd api && npx eslint --fix"],
};
```

---

## Configuration flags

| Flag | Default | What it does |
|------|---------|-------------|
| `--non-interactive` | Off | Skips all prompts, uses defaults. Useful for CI or scripted setup |
| `--skip-ci` | Off | Don't create `.github/workflows/ci.yml` |
| `--skip-claude` | Off | Don't scaffold `CLAUDE.md` |
| `--skip-prettier` | Off | Don't copy `.prettierrc` |
| `--conventional-commits` | Off | Enable commit message linting with commitlint |
| `--version` | — | Print the dx-template version |
| `--help` | — | Show usage information |

**Examples:**

```bash
# Full setup, no questions asked
bash setup.sh --non-interactive

# Everything except CI (you have your own CI)
bash setup.sh --skip-ci

# Include conventional commits enforcement
bash setup.sh --conventional-commits

# Minimal: just hooks and environment config
bash setup.sh --skip-ci --skip-claude --skip-prettier
```

---

## Customizing after setup

The setup script is a one-time bootstrapper. After it runs, you own all the generated files. Customize freely.

### Adding test runs to pre-commit

Edit `.lintstagedrc.mjs`:

```js
export default {
  "*.{ts,tsx}": ["eslint --fix"],
  "*.test.{ts,tsx}": ["vitest related --run"],
};
```

### Adding deploy steps to CI

Edit `.github/workflows/ci.yml`:

```yaml
jobs:
  check:
    # ... existing steps ...
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version-file: ".nvmrc"
          cache: npm
      - run: npm ci
      - run: npx tsc --noEmit
      - run: npm run build

  deploy:
    needs: check
    if: github.ref == 'refs/heads/main'
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      # Add your deploy steps here
```

### Changing the Node version

Edit `.nvmrc`:

```
22
```

CI will automatically pick up the new version on the next run.

### Adding project-specific rules to CLAUDE.md

Add rules under the `## Hard Rules` section:

```markdown
### Database

- Never write raw SQL — use the query builder
- All migrations must be reversible

### API

- All endpoints return JSON with `{ data, error, meta }` shape
- Use Zod schemas for request validation
```

---

## Rolling out to a team

### For a single project

1. Run `setup.sh` on one developer's machine
2. Commit and push the generated files
3. Every other developer runs `npm install` — Husky hooks activate automatically via the `prepare` script
4. Done. No manual setup needed per developer.

### For an entire organization

1. **Create the template:** Fork or use this repo as your org's template. Customize the defaults (Node version, prettier rules, CLAUDE.md base rules) to match your org's standards.

2. **New projects:** When creating a new repo on GitHub, select your template. The repo starts with all DX tooling pre-configured.

3. **Existing projects:** Run the setup script in each repo. For many repos, script it:

```bash
# List of repos to configure
REPOS=("frontend" "api" "mobile" "shared-lib")

for repo in "${REPOS[@]}"; do
  cd ~/code/$repo
  bash /path/to/setup.sh --non-interactive
  git add -A
  git commit -m "chore: configure DX tooling via dx-template"
  git push
  cd -
done
```

4. **Enforce consistency:** Add a CI check that verifies DX tooling is present:

```yaml
# .github/workflows/dx-check.yml
name: DX Check
on: [pull_request]
jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Verify DX files exist
        run: |
          test -f .nvmrc || (echo "Missing .nvmrc" && exit 1)
          test -f .editorconfig || (echo "Missing .editorconfig" && exit 1)
          test -f .husky/pre-push || (echo "Missing pre-push hook" && exit 1)
          test -f CLAUDE.md || (echo "Missing CLAUDE.md" && exit 1)
```

### What your team will experience

**Before dx-template:**
- Type errors discovered in CI, 5 minutes after pushing
- Inconsistent formatting across the team
- "Works on my machine" Node version issues
- No project rules document — tribal knowledge only
- New developers spend days understanding conventions

**After dx-template:**
- Type errors caught instantly before push
- Formatting auto-fixed on every commit
- Everyone on the same Node version
- Project rules documented and enforced by AI tools
- New developers onboard from `CLAUDE.md` in 15 minutes

---

## Troubleshooting

### Hooks not running after `npm install`

Make sure `package.json` has the `prepare` script:

```json
{
  "scripts": {
    "prepare": "husky"
  }
}
```

Then run `npm install` again. Husky activates during the `prepare` lifecycle.

### `tsc --noEmit` fails on pre-push but code compiles fine in IDE

Your IDE might be using a different TypeScript version or `tsconfig.json`. Run `npx tsc --noEmit` manually to see the exact errors. Common causes:
- IDE has `skipLibCheck: true` but `tsconfig.json` doesn't
- Different `strict` mode settings
- Stale type definitions in `node_modules`

Fix: `rm -rf node_modules && npm install`, then run `npx tsc --noEmit` again.

### `next lint` not found (Next.js 16)

Next.js 16 removed the `next lint` CLI command. Use `npx eslint .` directly instead. The setup script already handles this — it only configures `eslint --fix` in lint-staged, not `next lint`.

### lint-staged runs but doesn't fix anything

Check that your linter is actually installed:

```bash
npx eslint --version    # Should print a version number
npx prettier --version  # Should print a version number (if using prettier)
```

If either is missing, install it:

```bash
npm install -D eslint        # ESLint
npm install -D prettier      # Prettier (optional)
```

### CI fails but local build passes

Usually a dependency mismatch. CI runs `npm ci` (clean install from lockfile) while locally you might have extra packages. Fix:

```bash
rm -rf node_modules package-lock.json
npm install
```

Commit the updated `package-lock.json`.

### Setup script fails on macOS with `mapfile: command not found`

This was a Bash 3 compatibility issue that has been fixed. If you're running an old version of the script, re-download it:

```bash
curl -fsSL https://raw.githubusercontent.com/OutbuildHQ/dx-template/main/setup.sh | bash
```

### Hooks are too slow

If pre-commit takes more than 2-3 seconds:
- Make sure lint-staged is only running on staged files (check `.lintstagedrc.mjs`)
- Remove any `prettier --write` rules for file types you don't actually format
- Consider using [eslint_d](https://github.com/mantoni/eslint_d.js) for faster ESLint execution

If pre-push takes more than 10 seconds:
- This is normal for large TypeScript projects
- Consider adding `skipLibCheck: true` to `tsconfig.json` to skip checking `.d.ts` files
- Use TypeScript's `incremental` mode: add `"incremental": true` and `"tsBuildInfoFile": ".tsbuildinfo"` to `tsconfig.json`

---

## Philosophy

### Why these specific tools?

**Husky** — The most widely adopted git hooks manager for JavaScript projects. Simple API, one-line hooks, zero-config for team members after `npm install`.

**lint-staged** — Without it, pre-commit hooks would lint the entire codebase on every commit. lint-staged runs only on changed files, keeping commits fast.

**TypeScript type-checking on push** — Catches a whole class of bugs that linters miss. Placed on push (not commit) because it checks the entire project, which takes a few seconds. You commit frequently; you push deliberately.

**GitHub Actions** — Runs on GitHub's infrastructure. No external service to configure. The workflow is a YAML file in the repo — reviewable, version-controlled, forkable.

**CLAUDE.md** — A project rules file that both humans and AI can read. As AI-assisted development becomes standard, having a machine-readable rules document means your conventions are followed even when you're not writing the code yourself.

### What we intentionally don't include

- **Testing framework** — Vitest, Jest, Playwright, Cypress — too many valid choices. Bring your own.
- **CSS / styling** — Tailwind, CSS Modules, styled-components — project-specific. We don't touch it.
- **Deployment** — Vercel, AWS, Railway — infrastructure choices vary wildly. Add your own CI deploy step.
- **State management** — Redux, Zustand, Context — architectural decision that depends on your project.
- **Linter rules** — We run your linter; we don't configure its rules. Your `.eslintrc` or `eslint.config.mjs` is yours.

The goal is to provide the **plumbing** that every project needs, without imposing opinions on the **application** layer.

---

## Contributing

1. Fork this repo
2. Make your changes
3. Test by running `setup.sh` in a fresh project:
   ```bash
   mkdir /tmp/test-repo && cd /tmp/test-repo && git init
   echo '{"name":"test","dependencies":{"next":"^16.0.0"},"devDependencies":{"typescript":"^5.0.0","eslint":"^9.0.0"}}' > package.json
   bash /path/to/your-fork/setup.sh --non-interactive
   ```
4. Open a PR

---

## License

MIT
