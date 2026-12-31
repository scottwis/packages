# scottwis packages

A signed Arch Linux package repository served from GitHub Pages at
<https://scottwis.github.io/packages/>. It carries the latest release of each
project listed in [`projects.txt`](projects.txt); add a line there to publish
another project.

## Using the repository (pacman)

Import and trust the signing key
(fingerprint `53B0 8604 5C01 06DB 3DC6 49AD FF97 0E01 FB21 C20E`):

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

## How it is built

`publish.yml` rebuilds the whole site from scratch on every run, so it is
idempotent and has a single writer (the `pages` concurrency group). It runs
nightly, by hand, and when a project's release workflow sends a
`repository_dispatch` event of type `publish`:

```sh
gh api -X POST repos/scottwis/packages/dispatches -f event_type=publish
```

The sender needs a token with `Contents: read and write` on this repository.

Every package gets a detached signature, and `repo-add --sign` signs the
database. The private key lives only in the `GPG_PRIVATE_KEY` secret; the
fingerprint is the `GPG_KEY_ID` repository variable.
