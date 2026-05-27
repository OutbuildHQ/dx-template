# Project Name

<!-- Describe what this project does in 1-2 sentences -->

## Tech Stack

- **Framework**: <!-- Next.js / Vite / Expo / Node -->
- **Language**: TypeScript
- **Package Manager**: npm
- **Node Version**: 22

## Hard Rules

### General

- All new files must be TypeScript (`.ts` or `.tsx`)
- Use path aliases (`@/`) for imports within `src/`
- Do not commit `.env` files — use `.env.example` for documentation
- Run `tsc --noEmit` before pushing (enforced by pre-push hook)
- Prefer editing existing files over creating new ones

## Design Tokens

```css
/* Add your CSS custom properties or design token values here */
```

## Environment Variables

```env
# Copy from .env.example and document each variable
```

## Commands

| Command | Description |
|---------|-------------|
| `npm run dev` | Start development server |
| `npm run build` | Production build |
| `tsc --noEmit` | Type-check |
