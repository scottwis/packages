#!/usr/bin/env bash
# Rebuilds site/ from scratch: the newest release of every project in
# projects.txt, signed, plus a signed pacman database per architecture.
set -euo pipefail
cd "$(dirname "$0")"

REPO=scottwis                                  # pacman repo name: [scottwis]
KEY=${GPG_KEY_ID:?set GPG_KEY_ID to the signing key fingerprint}

rm -rf site
mkdir -p site

while read -r repo pkg; do
  [[ -z $repo || $repo == \#* ]] && continue
  tmp=$(mktemp -d)
  gh release download --repo "$repo" --pattern "$pkg-*.pkg.tar.zst" --dir "$tmp"
  for f in "$tmp"/*.pkg.tar.zst; do
    arch=$(bsdtar -xOf "$f" .PKGINFO | sed -n 's/^arch = //p')
    mkdir -p "site/arch/$arch"
    mv "$f" "site/arch/$arch/"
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

find site -type f | sort
