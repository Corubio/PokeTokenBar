# PokeTokenBar — Kalos to Paldea

A lightweight fork of [chattymin/PokeTokenBar](https://github.com/chattymin/PokeTokenBar) that opens the National Dex
from #649 to #1025. It is a small patch on the `gen6-9` branch, rebased on every upstream release
([upstream issue #483](https://github.com/chattymin/PokeTokenBar/issues/483)).

## What changes

- Eggs hatch, evolve and graduate across all nine generations, with Kalos, Alola, Galar and Paldea in the Pokédex.
- Species #650 to #1025 animate in the Black/White pixel style: the strips of the Essentials Animated Pokemon System
  (pinned copy at `rh-hideout-chinese/pokemon-engine`), sliced into GIFs on download. Xerneas's front comes from
  Showdown's `gen5ani`. Nothing is bundled: sprites download on first use, like upstream's.
- Evolutions added after Gen 5 join the lines they belong to: Scyther can become Kleavor, Bisharp Kingambit, Eevee
  Sylveon. A Pokémon you are raising keeps its planned route, and grows one stage further if its last form now
  evolves.
- Graduates whose line used to stop early (Primeape, Farfetch'd, Mr. Mime, Girafarig, Dunsparce, Qwilfish, Ursaring,
  Corsola, Stantler, Linoone, Basculin, Bisharp) evolve into their new final form when the save loads, keeping their
  profile and rarity.
- The update check offers this fork's releases instead of upstream's, and opens the release page: Homebrew installs
  upstream.

The save format is unchanged (`poketokenbar.save`, schema 2), so the fork reads an upstream save as is.

## Install

1. Quit PokeTokenBar and download `PokeTokenBar-<version>.zip` from the latest release.
2. Unzip it and move `PokeTokenBar.app` to `/Applications`, replacing the old one.
3. The app is signed ad hoc and not notarized. The first time, right-click it and choose **Open**, or run
   `xattr -dr com.apple.quarantine /Applications/PokeTokenBar.app`.
4. If you installed upstream with Homebrew, run `brew uninstall --cask poke-token-bar` first, so `brew upgrade` does
   not replace the fork.

Your Pokédex, items and settings stay where they were (`~/Library/Application Support/PokeTokenBar`).

## Going back

Install upstream again. Upstream has not been tried with a save holding species above #649: export a save first
(Settings → Save transfer) so you can come back to it.
