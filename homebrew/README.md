# Homebrew tap setup

This directory holds the seed formula for the Homebrew tap that ships `space-cli`.

## One-time tap setup

1. Create a new public GitHub repository named **`homebrew-tap`** under the `space-org` organization.
2. Copy `space-cli.rb` from this directory into `Formula/space-cli.rb` in the new repo and commit it on `main`.
3. Create a fine-grained personal access token with `contents: write` on `space-org/homebrew-tap`.
4. In the `space-cli` repo settings, add that token as a secret named **`HOMEBREW_TAP_TOKEN`**.

After that, every `v*` tag pushed to `space-cli` triggers the `homebrew` job in `.github/workflows/release.yml`, which re-renders `Formula/space-cli.rb` with the new version + checksums and commits it to the tap repo.

## Users install via

```sh
brew install space-org/tap/space-cli
```

Homebrew expands `space-org/tap` to `github.com/space-org/homebrew-tap`.

## Why a seed formula?

The release workflow rewrites the formula file on every tag. But the file has to exist on first checkout so the bump script has something to commit over. The initial SHA256 placeholders (`0000...`) are intentionally invalid so nobody installs from them by accident before the first real release completes.
