#!/usr/bin/env bash
set -euo pipefail

# ─────────────────────────────────────────────────────────────
# dx-template setup script
# Works in two modes:
#   1. Post-clone: run after "Use this template" on GitHub
#   2. Adoption:   curl -fsSL <url>/setup.sh | bash
# ─────────────────────────────────────────────────────────────

VERSION="1.0.0"
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'
BOLD='\033[1m'

# ── Flags ────────────────────────────────────────────────────
NON_INTERACTIVE=false
SKIP_CI=false
SKIP_CLAUDE=false
SKIP_PRETTIER=false
CONVENTIONAL_COMMITS=false

for arg in "$@"; do
  case $arg in
    --non-interactive) NON_INTERACTIVE=true ;;
    --skip-ci) SKIP_CI=true ;;
    --skip-claude) SKIP_CLAUDE=true ;;
    --skip-prettier) SKIP_PRETTIER=true ;;
    --conventional-commits) CONVENTIONAL_COMMITS=true ;;
    --version) echo "dx-template v$VERSION"; exit 0 ;;
    --help)
      echo "Usage: setup.sh [flags]"
      echo ""
      echo "Flags:"
      echo "  --non-interactive       Run with defaults, no prompts"
      echo "  --skip-ci               Skip GitHub Actions CI setup"
      echo "  --skip-claude           Skip CLAUDE.md scaffolding"
      echo "  --skip-prettier         Skip prettier config"
      echo "  --conventional-commits  Enable commit message linting"
      echo "  --version               Print version"
      echo "  --help                  Show this help"
      exit 0
      ;;
  esac
done

# ── Helpers ──────────────────────────────────────────────────
info()    { echo -e "${BLUE}info${NC}  $1"; }
success() { echo -e "${GREEN}done${NC}  $1"; }
warn()    { echo -e "${YELLOW}skip${NC}  $1"; }
fail()    { echo -e "${RED}fail${NC}  $1"; exit 1; }

ask() {
  local prompt="$1" default="$2"
  if $NON_INTERACTIVE || ! [[ -t 0 ]]; then
    echo "$default"
    return
  fi
  read -rp "$(echo -e "${BOLD}?${NC} $prompt [$default]: ")" answer
  echo "${answer:-$default}"
}

ask_yn() {
  local prompt="$1" default="$2"
  if $NON_INTERACTIVE || ! [[ -t 0 ]]; then
    [[ "$default" == "y" ]] && return 0 || return 1
  fi
  read -rp "$(echo -e "${BOLD}?${NC} $prompt [${default}]: ")" answer
  answer="${answer:-$default}"
  [[ "$answer" =~ ^[Yy] ]]
}

write_if_missing() {
  local file="$1" content="$2" label="$3"
  if [[ -f "$file" ]]; then
    warn "$label already exists"
    return 1
  fi
  echo "$content" > "$file"
  success "Created $label"
  return 0
}

# ── Step 1: Detect git root ─────────────────────────────────
GIT_ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || fail "Not a git repository. Run 'git init' first."
cd "$GIT_ROOT"
info "Git root: $GIT_ROOT"

# ── Step 2: Detect package manager ──────────────────────────
if [[ -f "pnpm-lock.yaml" ]]; then
  PKG_MGR="pnpm"
  INSTALL_CMD="pnpm add -D"
  CI_CACHE="pnpm"
elif [[ -f "yarn.lock" ]]; then
  PKG_MGR="yarn"
  INSTALL_CMD="yarn add -D"
  CI_CACHE="yarn"
else
  PKG_MGR="npm"
  INSTALL_CMD="npm install --save-dev"
  CI_CACHE="npm"
fi
info "Package manager: $PKG_MGR"

# ── Step 3: Detect monorepo vs single project ───────────────
IS_MONOREPO=false
MONOREPO_STYLE=""
SUB_PROJECTS=()

if [[ -f "package.json" ]] && grep -q '"workspaces"' package.json 2>/dev/null; then
  IS_MONOREPO=true
  MONOREPO_STYLE="workspaces"
  info "Monorepo detected (workspaces)"
else
  PKG_COUNT=0
  for p in $(find . -maxdepth 2 -name "package.json" ! -path "./node_modules/*" ! -path "./package.json" 2>/dev/null); do
    SUB_PROJECTS+=("$(dirname "$p")")
    PKG_COUNT=$((PKG_COUNT + 1))
  done
  if [[ $PKG_COUNT -gt 1 ]]; then
    IS_MONOREPO=true
    MONOREPO_STYLE="loose"
    info "Monorepo detected (loose): ${SUB_PROJECTS[*]}"
  fi
fi

# ── Step 4: Detect framework ────────────────────────────────
detect_framework() {
  local pkg="$1"
  if grep -q '"next"' "$pkg" 2>/dev/null; then
    echo "nextjs"
  elif grep -q '"expo"' "$pkg" 2>/dev/null; then
    echo "expo"
  elif grep -q '"react-native"' "$pkg" 2>/dev/null; then
    echo "react-native"
  elif grep -q '"vite"' "$pkg" 2>/dev/null; then
    echo "vite"
  else
    echo "node"
  fi
}

if [[ -f "package.json" ]]; then
  FRAMEWORK=$(detect_framework "package.json")
else
  FRAMEWORK="node"
fi
info "Framework: $FRAMEWORK"

# ── Step 5: Ensure root package.json exists (loose monorepos) ─
if ! [[ -f "package.json" ]]; then
  PROJECT_NAME=$(basename "$GIT_ROOT")
  cat > package.json << PKGJSON
{
  "name": "$PROJECT_NAME",
  "version": "1.0.0",
  "private": true,
  "scripts": {
    "prepare": "husky"
  }
}
PKGJSON
  success "Created root package.json"
fi

# ── Step 6: Install DX dependencies ─────────────────────────
info "Installing DX dependencies..."
DEPS="husky lint-staged"
if $CONVENTIONAL_COMMITS; then
  DEPS="$DEPS @commitlint/cli @commitlint/config-conventional"
fi
$INSTALL_CMD $DEPS 2>/dev/null
success "Installed: $DEPS"

# ── Step 7: Set up Husky ────────────────────────────────────
if [[ -d ".husky" ]] && [[ -f ".husky/pre-push" ]]; then
  warn "Husky already configured"
else
  npx husky init 2>/dev/null

  # pre-commit: lint-staged
  echo "npx lint-staged" > .husky/pre-commit
  success "Created .husky/pre-commit (lint-staged)"

  # pre-push: type-check
  echo "npx tsc --noEmit" > .husky/pre-push
  success "Created .husky/pre-push (tsc)"

  # Remove default pre-commit if husky init created one with "npm test"
  if [[ -f ".husky/pre-commit" ]] && grep -q "npm test" .husky/pre-commit 2>/dev/null; then
    echo "npx lint-staged" > .husky/pre-commit
  fi
fi

# commit-msg hook (optional)
if $CONVENTIONAL_COMMITS; then
  echo 'npx --no -- commitlint --edit "$1"' > .husky/commit-msg
  success "Created .husky/commit-msg (conventional commits)"
fi

# ── Step 8: lint-staged config ───────────────────────────────
if [[ -f ".lintstagedrc.mjs" ]] || [[ -f ".lintstagedrc.js" ]] || [[ -f ".lintstagedrc.json" ]]; then
  warn "lint-staged config already exists"
else
  HAS_PRETTIER=false
  if [[ -f ".prettierrc" ]] || [[ -f "prettier.config.mjs" ]] || grep -q '"prettier"' package.json 2>/dev/null; then
    HAS_PRETTIER=true
  fi

  HAS_ESLINT=false
  if [[ -f "eslint.config.mjs" ]] || [[ -f ".eslintrc.json" ]] || [[ -f ".eslintrc.js" ]] || grep -q '"eslint"' package.json 2>/dev/null; then
    HAS_ESLINT=true
  fi

  STAGED_CONFIG="export default {\n"
  if $HAS_ESLINT; then
    STAGED_CONFIG+="  \"*.{ts,tsx}\": [\"eslint --fix\"],\n"
  fi
  if $HAS_PRETTIER; then
    STAGED_CONFIG+="  \"*.{ts,tsx,json,md,css}\": [\"prettier --write\"],\n"
  fi
  # Fallback if neither is installed
  if ! $HAS_ESLINT && ! $HAS_PRETTIER; then
    STAGED_CONFIG+="  \"*.{ts,tsx}\": [\"echo 'No linter configured'\"],\n"
  fi
  STAGED_CONFIG+="};\n"

  echo -e "$STAGED_CONFIG" > .lintstagedrc.mjs
  success "Created .lintstagedrc.mjs"
fi

# ── Step 9: .nvmrc ──────────────────────────────────────────
if [[ -f ".nvmrc" ]]; then
  warn ".nvmrc already exists ($(cat .nvmrc))"
else
  NODE_VER="22"
  if grep -q '"node"' package.json 2>/dev/null; then
    DETECTED=$(grep -oE '"node":\s*"[^"]*"' package.json | grep -oE '[0-9]+' | head -1)
    if [[ -n "$DETECTED" ]] && [[ "$DETECTED" -ge 18 ]]; then
      NODE_VER="$DETECTED"
    fi
  fi
  echo "$NODE_VER" > .nvmrc
  success "Created .nvmrc ($NODE_VER)"
fi

# ── Step 10: .editorconfig ──────────────────────────────────
write_if_missing ".editorconfig" "root = true

[*]
indent_style = space
indent_size = 2
end_of_line = lf
charset = utf-8
trim_trailing_whitespace = true
insert_final_newline = true

[*.md]
trim_trailing_whitespace = false

[Makefile]
indent_style = tab" ".editorconfig"

# ── Step 11: CI workflow ────────────────────────────────────
if ! $SKIP_CI; then
  mkdir -p .github/workflows

  DEFAULT_BRANCH=$(ask "Default branch name" "main")

  case "$FRAMEWORK" in
    nextjs)    BUILD_CMD="npm run build" ;;
    vite)      BUILD_CMD="npx vite build" ;;
    expo)      BUILD_CMD="npx expo export --platform web" ;;
    *)         BUILD_CMD="npm run build --if-present" ;;
  esac

  CI_INSTALL="npm ci"
  if [[ "$PKG_MGR" == "pnpm" ]]; then
    CI_INSTALL="pnpm install --frozen-lockfile"
  elif [[ "$PKG_MGR" == "yarn" ]]; then
    CI_INSTALL="yarn install --frozen-lockfile"
  fi

  cat > .github/workflows/ci.yml << CIYML
name: CI

on:
  push:
    branches: [$DEFAULT_BRANCH]
  pull_request:
    branches: [$DEFAULT_BRANCH]

jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version-file: ".nvmrc"
          cache: $CI_CACHE
      - run: $CI_INSTALL
      - run: npx tsc --noEmit
      - run: $BUILD_CMD
CIYML
  success "Created .github/workflows/ci.yml ($FRAMEWORK, branch: $DEFAULT_BRANCH)"
else
  warn "CI setup skipped"
fi

# ── Step 12: CLAUDE.md ──────────────────────────────────────
if ! $SKIP_CLAUDE; then
  if [[ -f "CLAUDE.md" ]] || [[ -f "Claude.MD" ]] || [[ -f "claude.md" ]]; then
    warn "CLAUDE.md already exists"
  else
    PROJECT_NAME=$(basename "$GIT_ROOT")

    case "$FRAMEWORK" in
      nextjs)
        FRAMEWORK_LABEL="Next.js (App Router)"
        DEV_CMD="npm run dev"
        BUILD_CMD_DOC="npm run build"
        RULES="### Next.js

- Use App Router for all new routes
- Wrap \`useSearchParams()\` in a \`<Suspense>\` boundary — builds fail without this
- Prefer Server Components; add \`\"use client\"\` only when state or browser APIs are needed
- Do not create \`app/api/\` routes unless this project explicitly serves as a backend"
        ;;
      expo)
        FRAMEWORK_LABEL="Expo (React Native)"
        DEV_CMD="npx expo start"
        BUILD_CMD_DOC="npx expo export"
        RULES="### Expo

- Use Expo Router for navigation
- Enable typed routes (\`experiments.typedRoutes: true\`)
- Test on both iOS and Android before pushing
- Use \`expo-secure-store\` for sensitive data, not AsyncStorage"
        ;;
      vite)
        FRAMEWORK_LABEL="Vite"
        DEV_CMD="npm run dev"
        BUILD_CMD_DOC="npm run build"
        RULES="### Vite

- Configure path aliases in both \`tsconfig.json\` and \`vite.config.ts\`
- Use dynamic imports for route-level code splitting"
        ;;
      *)
        FRAMEWORK_LABEL="Node.js"
        DEV_CMD="npm run dev"
        BUILD_CMD_DOC="npm run build"
        RULES="### Node.js

- Use ES modules (\`\"type\": \"module\"\` in package.json)
- Handle graceful shutdown (SIGTERM / SIGINT)"
        ;;
    esac

    cat > CLAUDE.md << CLAUDEMD
# $PROJECT_NAME

<!-- Describe what this project does in 1-2 sentences -->

## Tech Stack

- **Framework**: $FRAMEWORK_LABEL
- **Language**: TypeScript
- **Package Manager**: $PKG_MGR
- **Node Version**: $(cat .nvmrc)

## Hard Rules

$RULES

### General

- All new files must be TypeScript (\`.ts\` or \`.tsx\`)
- Use path aliases (\`@/\`) for imports within \`src/\`
- Do not commit \`.env\` files — use \`.env.example\` for documentation
- Run \`tsc --noEmit\` before pushing (enforced by pre-push hook)
- Prefer editing existing files over creating new ones

## Design Tokens

\`\`\`css
/* Add your CSS custom properties or design token values here */
\`\`\`

## Environment Variables

\`\`\`env
# Copy from .env.example and document each variable
\`\`\`

## Commands

| Command | Description |
|---------|-------------|
| \`$DEV_CMD\` | Start development server |
| \`$BUILD_CMD_DOC\` | Production build |
| \`tsc --noEmit\` | Type-check |
CLAUDEMD
    success "Created CLAUDE.md ($FRAMEWORK_LABEL)"
  fi
else
  warn "CLAUDE.md setup skipped"
fi

# ── Step 13: Add engines to package.json if missing ─────────
if ! grep -q '"engines"' package.json 2>/dev/null; then
  # Use node to insert engines field (portable JSON manipulation)
  if command -v node &>/dev/null; then
    node -e "
      const fs = require('fs');
      const pkg = JSON.parse(fs.readFileSync('package.json', 'utf8'));
      if (!pkg.engines) {
        pkg.engines = { node: '>=$(cat .nvmrc).0.0', npm: '>=10.0.0' };
        fs.writeFileSync('package.json', JSON.stringify(pkg, null, 2) + '\n');
      }
    "
    success "Added engines to package.json"
  else
    warn "Node not available — skipped engines field"
  fi
else
  warn "engines already set in package.json"
fi

# ── Step 14: Add prepare script if missing ───────────────────
if ! grep -q '"prepare"' package.json 2>/dev/null; then
  if command -v node &>/dev/null; then
    node -e "
      const fs = require('fs');
      const pkg = JSON.parse(fs.readFileSync('package.json', 'utf8'));
      if (!pkg.scripts) pkg.scripts = {};
      if (!pkg.scripts.prepare) {
        pkg.scripts.prepare = 'husky';
        fs.writeFileSync('package.json', JSON.stringify(pkg, null, 2) + '\n');
      }
    "
    success "Added prepare script to package.json"
  fi
else
  warn "prepare script already exists"
fi

# ── Summary ──────────────────────────────────────────────────
echo ""
echo -e "${BOLD}────────────────────────────────────────${NC}"
echo -e "${GREEN}${BOLD}dx-template setup complete${NC}"
echo -e "${BOLD}────────────────────────────────────────${NC}"
echo ""
echo "  Framework:       $FRAMEWORK"
echo "  Package manager: $PKG_MGR"
echo "  Node version:    $(cat .nvmrc)"
if $IS_MONOREPO; then
  echo "  Monorepo:        $MONOREPO_STYLE"
fi
echo ""
echo -e "${BOLD}Next steps:${NC}"
echo "  1. Fill in CLAUDE.md with your project rules"
echo "  2. Review .github/workflows/ci.yml branch names"
echo "  3. Stage a file and commit to test pre-commit hook"
echo "  4. Push to test pre-push hook"
echo ""
