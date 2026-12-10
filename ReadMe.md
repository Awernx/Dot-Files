# Dot-Files

A cross-platform dotfiles and system configuration deployment framework powered by GNU Make, POSIX Shell (`Makefile.helper`), and PowerShell (`Makefile.helper.ps1`). Supports macOS, Linux, and Windows from a single declarative configuration.

---

## Quick Start & Usage

### Prerequisites

- **macOS / Linux:** `make`, POSIX `/bin/sh`, and optionally `stow` (GNU Stow) for fast 1:1 symlinking.
- **Windows:** `make`, PowerShell 7 (`pwsh.exe`), and **Developer Mode** enabled (`Settings → System → For developers`) if using `symlink` rules.

### Common Commands

| Command                                                      | Description                                                                                                                           |
| :----------------------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------ |
| `make <machine>`                                             | Deploy all packages and run `post_hook` for `<machine>` (e.g., `make ergo`, `make elebook`).                                          |
| `make unstow-<machine>`                                      | Remove all deployed symlinks, junctions, hardlinks, and copied files for `<machine>`.                                                 |
| `make <machine> USER_TARGET=/tmp/user ROOT_TARGET=/tmp/root` | **Sandbox mode:** Test deployment in temporary directories without touching live system files (`post_hook` is automatically skipped). |

### Configured Machines

| Machine      | OS / Role            | Packages                                                       |
| :----------- | :------------------- | :------------------------------------------------------------- |
| `macbookpro` | macOS Workstation    | `OS-Common-Unix`, `OS-MacOS`, `ENV-MacBookPro`                 |
| `mjolnir`    | Linux Server / Host  | `OS-Common-Unix`, `OS-Linux`, `ENV-Mjolnir`                    |
| `elebook`    | elementary OS Laptop | `OS-Common-Unix`, `OS-Linux`, `OS-ElementaryOS`, `ENV-Elebook` |
| `ergo`       | Windows Workstation  | `OS-Windows`, `OS-Common-Unix`                                 |

---

## Quick Reference: Rule Schema

All configuration in `Makefile` follows the declarative schema:

```makefile
<Owner>.<Scope>.<Rule> := <patterns or src:dst mappings>
```

### 1. `<Owner>` (Precedence: Lowest → Highest)

- `<Package>` — Applies whenever `<Package>` is deployed (e.g., `OS-Common-Unix`).
- `<Machine>` — Applies to all packages deployed on `<Machine>` (e.g., `ergo`).
- `<Machine>.<Package>` — Applies only to `<Package>` when deployed on `<Machine>` (e.g., `ergo.OS-Windows`).

### 2. `<Scope>`

- `user` — Deploys `<Package>/USER` → `$(USER_TARGET)` (`$HOME` on Unix, `%USERPROFILE%` on Windows).
- `sudo_user` — Deploys `<Package>/USER` → `$(SUDO_USER_TARGET)` (`/root` on Unix; skipped on Windows or when `<machine>.sudo_user.skip := 1`).
- `root` — Deploys `<Package>/ROOT` → `$(ROOT_TARGET)` (`/` on Unix, `C:/` on Windows).

### 3. `<Rule>`

| Rule       | Platform | Behavior                                                                                                                                                                                                                    |
| :--------- | :------- | :-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `include`  | All      | Allowlist of paths/globs. `user` and `root` are **default-allow** (if empty, everything deploys); `sudo_user` is **default-deny**. Defining `<Machine>.<Package>.<Scope>.include` **replaces** `<Package>.<Scope>.include`. |
| `exclude`  | All      | Blocklist of paths/globs. **Additive** across all layers and **always overrides** `include`.                                                                                                                                |
| `map`      | All      | Translates source paths to custom destinations via `src:dst` (e.g., `.config/zed:AppData/Local/Zed`).                                                                                                                       |
| `copy`     | All      | Deploys files as standard copies (default fallback on Windows; preserves permissions on Unix). Accepts inline `src:dst`.                                                                                                    |
| `hardlink` | Windows  | Links individual files via NTFS HardLink while recursing into folders so deeper `copy`/`exclude` rules still apply. Accepts inline `src:dst`.                                                                               |
| `symlink`  | Windows  | Links individual files via SymbolicLink (requires Developer Mode or Admin) while recursing into folders. Accepts inline `src:dst`.                                                                                          |
| `junction` | Windows  | Links an entire directory via NTFS Directory Junction without recursing into its children. Accepts inline `src:dst`.                                                                                                        |

### 4. Pattern Syntax

- **Exact path / prefix:** `.config/zed` matches `.config/zed` and everything inside it.
- **Glob wildcard:** `*.bak` or `.config/*/cache` (`*` and `?` match within path segments).
- **Regex:** `re:com\.googlecode\.iterm2\.plist` matches against the relative path or filename.
- **Spaces:** Escape spaces with `\ ` (e.g., `Start\ Menu/Programs/Startup`).

---

## Repository Structure

```text
Dot-Files/
├── Makefile                 # Entrypoint, machine definitions, and rule resolution engine
├── Makefile.helper          # POSIX shell deployment engine (macOS & Linux)
├── Makefile.helper.ps1      # PowerShell deployment engine (Windows)
├── OS-Common-Unix/          # Shared shell, git, vim, and editor configs
│   └── USER/
├── OS-Linux/                # Linux-specific configs
├── OS-ElementaryOS/         # elementary OS configs (USER/ and ROOT/)
├── OS-MacOS/                # macOS configs
├── OS-Windows/              # Windows configs (PowerShell, Windows Terminal, AutoHotkey, etc.)
└── ENV-<Machine>/           # Machine-specific overrides and system files
```

Every package contains a `USER/` directory (mapped to user home) and/or a `ROOT/` directory (mapped to system root).

---

## How It Works Under the Hood

### 1. Rule Resolution (`Makefile`)

When `make <machine>` runs, `Makefile` iterates through `<machine>.packages` and resolves rules across three inheritance layers:

- **Include rules (`resolve_include`):** If `<machine>.<pkg>.<scope>.include` is defined, it replaces `<pkg>.<scope>.include`. Otherwise, it merges `<pkg>` and `<machine>` includes.
- **Additive rules (`resolve_additive`):** Merges `<pkg>`, `<machine>`, and `<machine>.<pkg>` values together for `exclude`, `map`, `copy`, `hardlink`, `symlink`, and `junction`.

### 2. The 3-Stage Deployment Pipeline

Both `Makefile.helper` (Unix) and `Makefile.helper.ps1` (Windows) process each scope through the same deterministic 3-stage pipeline:

1. **Stage 1 — Filter:**
    - Ignores OS metadata files (`.DS_Store`, `.stow-local-ignore`, `Thumbs.db`, `desktop.ini`).
    - Evaluates `exclude` rules first (immediate rejection).
    - Evaluates `include` allowlists (or falls back to scope default: allow for `user`/`root`, deny for `sudo_user`).
2. **Stage 2 — Remap:**
    - Collects all explicit `map` rules plus any inline `src:dst` shorthands from strategy rules (`copy`, `hardlink`, `symlink`, `junction`).
    - Applies **longest-prefix matching** so nested path overrides resolve accurately.
3. **Stage 3 — Strategy Execution:**
    - **On Unix (`Makefile.helper`):**
        - _Fast Path:_ When GNU Stow is available and no `include`, `map`, `copy`, or glob `exclude` rules are active, it reconciles any pre-existing absolute symlinks and runs `stow --no-folding` for rapid 1:1 directory tree linking.
        - _Surgical Path:_ Falls back to per-file `ln -s` or `install`/`cp` (automatically setting `0440` permissions on `etc/sudoers.d/*` files).
    - **On Windows (`Makefile.helper.ps1`):**
        - _Pass 1 (Directories):_ Traverses directories shallowest-first. Any directory matching a `junction` rule is linked as an NTFS Junction and its children are skipped.
        - _Pass 2 (Files):_ Evaluates remaining files using **longest-path specificity** to pick `hardlink`, `symlink`, or `copy` (falling back to `copy` if a hardlink crosses drive volumes).

### 3. Clean Removal (`unstow-<machine>`)

Running `make unstow-<machine>` runs the exact same 3-stage resolution in `remove` mode—unlinking junctions (safely via `rmdir` so repository source files are never deleted), deleting deployed links/copies, and pruning empty parent directories up to the target root.
