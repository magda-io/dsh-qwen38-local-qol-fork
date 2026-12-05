# MAGDA maintenance of dsh-qwen38-local-qol

This fork of [Yunado/dsh-qwen38-local-qol](https://github.com/Yunado/dsh-qwen38-local-qol) carries the revision of the plugin that [MAGDA](https://github.com/magda-io/magda)'s Agent Workspace runtime image (`magda-agent-runtime`) installs for a locally served Qwen model ([magda-io/magda#3998](https://github.com/magda-io/magda/issues/3998)). The plugin is MIT licensed; `LICENSE` keeps the upstream copyright notice and ships in the package.

MAGDA keeps upstream's behaviour and changes as little as it can, so that new upstream releases are cheap to adopt. MAGDA's integration (which parts of the plugin it mounts, and how it configures them) lives in the MAGDA repository, not here.

## Branches and tags

| Ref | Purpose |
|---|---|
| `upstream/<version>` branch, e.g. `upstream/0.3.8` | The upstream release, unchanged: the baseline for review and forward-ports. |
| `magda` branch | MAGDA's revision: the baseline plus reviewed MAGDA changes. Pull requests target it. |
| `magda/<upstream-version>/<magda-version>` tag, e.g. `magda/0.3.8/1.0.0` | A MAGDA release: an annotated tag on a `magda` merge commit. |
| `main` branch | The repository default, mirroring upstream. MAGDA work doesn't land here. |

`package.json`'s version on a release commit is `<upstream-version>-magda.<magda-version>`, e.g. `0.3.8-magda.1.0.0`.

## MAGDA changes

Each is kept small and upstream-compatible:

- `imageInput` (default `true`): a deployment that serves the model text-only sets it `false`, and the adapter then declares text input only, so the harness doesn't attach images.
- `efforts` (default: every level, as upstream): a deployment that offers fewer reasoning levels lists them, and the adapter declares only those (`off` included only when listed), so the harness refuses the others (since `magda/0.3.8/1.0.1`). Trimming `thinkingBudgets` can't do it: the settings schema fills each level's budget back in.
- Auxiliary requests (`purpose: 'compaction'` and `'session-title'`) send `tool_choice: "none"` when they carry tools (since `magda/0.3.9/1.0.1`). The tools stay, so the request keeps the main turn's prompt-cache prefix, but the model can't answer a summary request with a tool call, which left the compaction without a summary ([magda-io/magda#4021](https://github.com/magda-io/magda/issues/4021)).
- (Upstream since 0.3.9, from MAGDA's [Yunado/dsh-qwen38-local-qol#5](https://github.com/Yunado/dsh-qwen38-local-qol/pull/5): a stream that ends without a `finish_reason` fails as `PROVIDER_PROTOCOL_ERROR`. MAGDA carried it as a change in `magda/0.3.8/1.0.1`.)
- `MAGDA.md`, `magda/` and the `magda-*` workflows: this maintenance process.

## CI

`MAGDA CI` (`.github/workflows/magda-ci.yml`) runs on pull requests into `magda` and pushes to it. It runs upstream's tests twice:

1. against upstream's development dependencies (`pnpm install --frozen-lockfile`);
2. against the DSH packages of the runtime archive MAGDA pins (`magda/dsh-runtime.env`, `magda/test-against-dsh-runtime.sh`). Update that file when MAGDA moves to another DSH release.

## Releasing

1. Merge the pull request into `magda` with a merge commit. The release commit sets `package.json`'s version to match the tag.
2. Create and push an annotated tag on that commit:

   ```sh
   git tag -a magda/<upstream-version>/<magda-version> <sha> -m "MAGDA dsh-qwen38-local-qol <upstream-version> release <magda-version>"
   git push origin refs/tags/magda/<upstream-version>/<magda-version>
   ```

   Never move or re-create a pushed tag; publish a new version instead.

3. Create the GitHub release on that tag: `gh release create <tag> --verify-tag --title ... --notes-file ...`. The notes state the upstream baseline, the MAGDA changes and how they were verified.
4. Publishing starts `MAGDA package release` (`.github/workflows/magda-release.yml`). It checks that the tag is annotated, that the version matches it and that the upstream baseline is an ancestor, runs both test sets, then attaches the `npm pack` tarball and `SHA256SUMS` and appends the checksum to the notes. Don't attach anything built locally.
5. Pin the release in MAGDA's `magda-agent-runtime/Dockerfile` (the tarball's URL and SHA-256) and link the release in the MAGDA pull request.

## Adopting a new upstream release

1. Fetch upstream and push its release commit unchanged as `upstream/<new-version>`.
2. Merge `upstream/<new-version>` into a branch from `magda`, resolve conflicts in the MAGDA changes above, and set the version to `<new-version>-magda.1.0.0`.
3. Open the pull request into `magda`. Read upstream's release notes and `DESIGN.md` for behaviour changes, and check them against MAGDA's integration (its behaviour-parity notes are in MAGDA's architecture docs).
4. Release it as above and update MAGDA's pin.
