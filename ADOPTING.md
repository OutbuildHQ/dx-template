# Adopting dx-template into an existing repository

This guide walks through adding DX tooling to a repo that already has code.

## Automated setup

```bash
curl -fsSL https://raw.githubusercontent.com/<org>/dx-template/main/setup.sh | bash
```

The script detects your framework, package manager, and existing config. It will not overwrite files that already exist.

## Manual setup

If you prefer to do it step by step:

### 1. Install dependencies

```bash
npm install -D husky lint-staged
```

### 2. Initialize Husky

```bash
npx husky init
```

### 3. Create pre-commit hook

```bash
echo "npx lint-staged" > .husky/pre-commit
```

### 4. Create pre-push hook

```bash
echo "npx tsc --noEmit" > .husky/pre-push
```

### 5. Add lint-staged config

Create `.lintstagedrc.mjs`:

```js
export default {
  "*.{ts,tsx}": ["eslint --fix"],
  // Add this line only if prettier is installed:
  "*.{ts,tsx,json,md,css}": ["prettier --write"],
};
```

### 6. Add CI workflow

Create `.github/workflows/ci.yml`:

```yaml
name: CI

on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version-file: ".nvmrc"
          cache: npm
      - run: npm ci
      - run: npx tsc --noEmit
      - run: npm run build
```

### 7. Create CLAUDE.md

Copy and customize from the [template](./templates/CLAUDE.md.tmpl). At minimum, fill in:
- Project description
- Hard rules specific to your codebase
- Tech stack

### 8. Add .nvmrc

```bash
echo "22" > .nvmrc
```

### 9. Add .editorconfig

```ini
root = true

[*]
indent_style = space
indent_size = 2
end_of_line = lf
charset = utf-8
trim_trailing_whitespace = true
insert_final_newline = true

[*.md]
trim_trailing_whitespace = false
```

### 10. Add engine constraints

In `package.json`:

```json
{
  "engines": {
    "node": ">=22.0.0",
    "npm": ">=10.0.0"
  }
}
```

## Verifying the setup

1. **Pre-commit**: Stage a `.ts` file with a lint error, then `git commit` — it should catch it
2. **Pre-push**: Introduce a type error, then `git push` — it should block
3. **CI**: Push to GitHub — the Actions workflow should run

## Monorepo notes

### Workspaces-style (package.json workspaces)

Husky goes at the root. lint-staged runs from root and scopes by file path.

### Loose-style (multiple independent package.json files)

The setup script creates a minimal root `package.json` for Husky. lint-staged config uses path patterns to route to the correct sub-project's linter.

Example `.lintstagedrc.mjs` for a loose monorepo:

```js
export default {
  "frontend/**/*.{ts,tsx}": ["cd frontend && npx eslint --fix"],
  "api/**/*.ts": ["cd api && npx eslint --fix"],
};
```
