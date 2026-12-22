# Sourced by the build scripts: puts the pinned engine source in $src, or stops.
source "$root/engine.env"
src="$root/third_party/audio.cpp"
if [[ ! -d "$src/.git" ]]; then
  git clone --depth 1 --branch "$ENGINE_TAG" "$ENGINE_REPO" "$src"
elif [[ "$(git -C "$src" rev-parse HEAD)" != "$ENGINE_SHA" ]]; then
  git -C "$src" fetch --depth 1 origin "refs/tags/$ENGINE_TAG:refs/tags/$ENGINE_TAG"
  git -C "$src" checkout --detach "$ENGINE_TAG"
fi
head="$(git -C "$src" rev-parse HEAD)"
[[ "$head" == "$ENGINE_SHA" ]] || { echo "Engine $ENGINE_TAG is $head, expected $ENGINE_SHA." >&2; exit 1; }
[[ -z "$(git -C "$src" status --porcelain --untracked-files=no)" ]] || { echo "Engine source has local changes." >&2; exit 1; }
