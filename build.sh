#!/usr/bin/env bash
# Rebuilds site/ from scratch: the newest release of every project in
# projects.txt, signed, with an index per package format (Arch today).
set -euo pipefail
cd "$(dirname "$0")"

REPO=scottwis                                  # pacman repo name: [scottwis]
KEY=${GPG_KEY_ID:?set GPG_KEY_ID to the signing key fingerprint}
# pacman fetches from arch/$arch, its own architecture, so a package built
# for "any" is placed in every one of these.
ARCHES=(aarch64 x86_64)

rm -rf site
mkdir -p site

while read -r repo pkg; do
  [[ -z $repo || $repo == \#* ]] && continue
  tmp=$(mktemp -d)
  gh release download --repo "$repo" --pattern "$pkg-*.pkg.tar.zst" --dir "$tmp"
  for f in "$tmp"/*.pkg.tar.zst; do
    arch=$(bsdtar -xOf "$f" .PKGINFO | sed -n 's/^arch = //p')
    if [[ $arch == any ]]; then
      for a in "${ARCHES[@]}"; do
        mkdir -p "site/arch/$a"
        cp "$f" "site/arch/$a/"
      done
    else
      mkdir -p "site/arch/$arch"
      mv "$f" "site/arch/$arch/"
    fi
  done
  rm -rf "$tmp"
done < projects.txt

for dir in site/arch/*/; do
  (
    cd "$dir"
    for p in *.pkg.tar.zst; do
      gpg --batch --yes --detach-sign --no-armor --local-user "$KEY" "$p"
    done
    repo-add --sign --key "$KEY" "$REPO.db.tar.gz" ./*.pkg.tar.zst
    # GitHub Pages does not serve symlinks; replace the ones repo-add made with copies.
    for l in *; do
      if [[ -L $l ]]; then cp --remove-destination "$(readlink "$l")" "$l"; fi
    done
  )
done

gpg --batch --export "$KEY" > site/scottwis.gpg
gpg --batch --export --armor "$KEY" > site/scottwis.asc
cp index.html site/
touch site/.nojekyll

# Pages serves no directory listings, so every directory below the root
# gets an index.html naming what it holds.
find site -mindepth 1 -type d | sort | while read -r dir; do
  rel=${dir#site/}
  {
    printf '<!DOCTYPE html><html><head><meta charset="utf-8"><title>%s</title></head><body><h1>/%s</h1><ul>\n' "$rel" "$rel"
    printf '<li><a href="../">../</a></li>\n'
    find "$dir" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort | while read -r d; do
      printf '<li><a href="%s/">%s/</a></li>\n' "$d" "$d"
    done
    find "$dir" -mindepth 1 -maxdepth 1 -type f ! -name index.html -printf '%f\t%s\n' | sort | while IFS=$'\t' read -r f size; do
      printf '<li><a href="%s">%s</a> <small>(%s bytes)</small></li>\n' "$f" "$f" "$size"
    done
    printf '</ul></body></html>\n'
  } > "$dir/index.html"
done

find site -type f | sort
