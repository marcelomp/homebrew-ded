# typed: false
# frozen_string_literal: true

# Homebrew formula for `ded` — a Rust TUI that lists running processes with a
# fuzzy filter and kills the selected one on Enter.
#
# ── Read this before editing ────────────────────────────────────────────────
#
# `ded` is an *interactive* TUI. It is deliberately not useful as a dependency
# of another formula: it needs a real terminal to do anything, so no other
# formula can meaningfully call it during a build. It is installed for people
# to run by hand. Do not add it to another formula's `depends_on`.
#
# Status of this file: everything is real. The repository is pushed as
# `marcelomp/ded-cli` and released with tag `v0.0.1`; the `sha256` below is
# the digest of that tag's GitHub archive tarball. While the repository is
# private, Homebrew cannot fetch the url — GitHub serves it only to
# authenticated requests — so stable installs start working for everyone
# once the repository is made public. See Formula/README.md for installing
# locally in the meantime, and for bumping.
#
# ────────────────────────────────────────────────────────────────────────────

class Ded < Formula
  desc "Interactively fuzzy-find and kill running processes"
  homepage "https://github.com/marcelomp/ded-cli"

  # ── Stable (released) source ───────────────────────────────────────────────
  #
  # This URL assumes the repository is pushed to GitHub as `marcelomp/ded-cli`
  # and released with a tag `v0.0.1`, matching the `version` in Cargo.toml. If
  # you tag without the `v`, change this URL to match — the formula's own
  # `version` is derived from the tag in this URL, so the two must agree.
  url "https://github.com/marcelomp/ded-cli/archive/refs/tags/v0.0.1.tar.gz"

  # The digest of the tag's GitHub archive tarball. Compute it from that URL,
  # never from a local `git archive` — GitHub's archive bytes differ from a
  # locally generated tarball. Recompute on every bump:
  #
  #   curl -fsSL https://github.com/marcelomp/ded-cli/archive/refs/tags/v0.0.1.tar.gz | shasum -a 256
  sha256 "4d129c68ea25b036f24a3bfc9f4383a94a56eb9728364f00993717777a8e18d4"

  license "MIT"

  # ── Development source ─────────────────────────────────────────────────────
  #
  # Builds the default branch instead of a release tarball:
  #
  #   brew install --HEAD marcelomp/ded-cli
  #
  # This stanza needs the remote to be reachable, exactly like the stable
  # `url` does: Homebrew resolves `head` by running `git clone` on this URL,
  # so it cannot work while the repository is private (https clone without
  # credentials fails). To exercise the formula against a local checkout in
  # the meantime, point the tapped copy's `head` at the checkout with an
  # explicit strategy — see Formula/README.md.
  #
  # `branch:` is mandatory for a git URL. The default branch is `main`.
  head "https://github.com/marcelomp/ded-cli.git", branch: "main"

  depends_on "rust" => :build

  # Denies the network during the build, test and postinstall phases. It does
  # NOT cover the fetch phase — Homebrew's network-access phases are only
  # :build, :test and :postinstall — and that is exactly what makes the `fetch`
  # method below work: it warms the cargo cache with the network still up, and
  # the `install` phase that follows runs `cargo install --offline`.
  deny_network_access!

  # `fetch` + `std_cargo_args` are a matched pair. Defining `fetch` makes
  # `fetch_defined?` true, which makes `std_cargo_args` append `--offline` to
  # the `cargo install` below — so the install phase never reaches the network.
  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    # std_cargo_args expands to roughly:
    #   --jobs N --locked --root=<prefix> --path=. [--offline]
    # `--locked` means Cargo.lock must exist and be up to date in the source
    # tree. It is committed (`.gitignore` only ignores `/target`), so keep it
    # that way: if Cargo.lock is ever dropped from the repository or a
    # dependency is bumped without refreshing it, this build fails.
    #
    # The installed binary is `ded` — the crate is `ded-cli` and declares
    # `[[bin]] name = "ded"` in Cargo.toml, which is what `cargo install` uses.
    system "cargo", "install", *std_cargo_args
  end

  test do
    # `ded` is a TUI, so this test touches only the non-interactive command
    # line surface. Never drive the TUI from here: the test block has no
    # terminal and `HOME` points at a throwaway directory.

    # `ded --version` prints the crate name and version from Cargo.toml, e.g.
    # "ded 0.0.1". The shape is matched rather than interpolating the formula's
    # own `version`, because the two disagree on a --HEAD build: Homebrew's head
    # spec has the literal version "HEAD" (that is why head installs live in
    # `Cellar/ded/HEAD`), so `"ded #{version}"` would expect "ded HEAD" while
    # the binary prints the Cargo.toml version. Matching the shape passes both.
    assert_match(/^ded \d+\.\d+\.\d+/, shell_output("#{bin}/ded --version"))

    # An unknown --signal is rejected by the argument parser before the TUI is
    # ever started, so this is safe with no terminal attached. clap exits 2 on
    # a usage error.
    assert_match "unknown signal", shell_output("#{bin}/ded --signal NOPE 2>&1", 2)
  end
end
