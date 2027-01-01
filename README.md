# scottwis packages

A signed package repository served from GitHub Pages at
<https://scottwis.github.io/packages/>. It carries the latest release of each
project listed in [`projects.txt`](projects.txt); add a line there to publish
another project.

Each package format lives under its own path. Arch Linux (`/arch`) is
published today; Debian/Ubuntu (`/deb`) and RPM (`/rpm`) are planned and will
be signed with the same key.

## Signing key

All formats are signed with one key, fingerprint
`53B0 8604 5C01 06DB 3DC6 49AD FF97 0E01 FB21 C20E`, published at
[`scottwis.asc`](https://scottwis.github.io/packages/scottwis.asc) (armored)
and [`scottwis.gpg`](https://scottwis.github.io/packages/scottwis.gpg)
(binary).

## Arch Linux (pacman)

Import and trust the key:

```sh
curl -fsSL https://scottwis.github.io/packages/scottwis.asc | sudo pacman-key --add -
sudo pacman-key --lsign-key 53B086045C0106DB3DC649ADFF970E01FB21C20E
```

Add the repository to `/etc/pacman.conf`:

```ini
[scottwis]
SigLevel = Required DatabaseRequired
Server = https://scottwis.github.io/packages/arch/$arch
```

Then:

```sh
sudo pacman -Sy huelight
```

## Debian/Ubuntu (apt) and RPM (dnf)

Not published yet. When they are, this section will carry the `signed-by`
sources line and the `.repo` file URL.

## How it is built

`publish.yml` rebuilds the whole site from scratch on every run, so it is
idempotent and has a single writer (the `pages` concurrency group). It runs
by hand and when a project's release workflow sends a `repository_dispatch`
event of type `publish`; nothing runs on a schedule, so a published site
changes only when a release does:

```sh
gh api -X POST repos/scottwis/packages/dispatches -f event_type=publish
```

The sender needs a token with `Contents: read and write` on this repository.

`build.sh` downloads each project's release assets, signs every package, and
builds the per-format indexes (for Arch, `repo-add --sign`). The private key
lives only in the `GPG_PRIVATE_KEY` secret; the fingerprint is the
`GPG_KEY_ID` repository variable.
