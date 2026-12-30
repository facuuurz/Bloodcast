# Code signing policy

**Status:** releases are not signed yet. Bloodcast applied to the SignPath Foundation on 29 December 2026 and is waiting for an answer. This page says how signing will work if it is accepted, and nothing here means that it was.

Once accepted: Free code signing provided by [SignPath.io](https://about.signpath.io/), certificate by [SignPath Foundation](https://signpath.org/). Windows will then show SignPath Foundation as the publisher.

## Who does what

| Role | Who |
|---|---|
| Committers and reviewers | [Facundo Ramirez (@facuuurz)](https://github.com/facuuurz) |
| Approvers | [Facundo Ramirez (@facuuurz)](https://github.com/facuuurz) |

Changes from anyone else arrive as pull requests and are reviewed before they are merged. Everyone in this table uses multi-factor authentication on GitHub and on SignPath.

## What is signed

Only `bloodcast.exe`, built from this repository. Its details always say product name `Bloodcast` and the version of the release. The Linux archive is not signed. Nothing built by others is signed as part of Bloodcast.

## From source to release

1. A version tag such as `v0.1.0` starts [`release.yml`](../.github/workflows/release.yml) on machines run by GitHub.
2. The workflow builds the program from that tag and runs the [desktop tests](BUILDING.md#tests).
3. Each release is approved by hand before it is signed.
4. The release page gets the archives and `SHA256SUMS.txt`.

No file built on a personal computer is ever published as a release.

## Privacy

This program will not transfer any information to other networked systems unless specifically requested by the user or the person installing or operating it. The [privacy policy](PRIVACY.md) has the details.

## Reporting a problem

If a signed file looks wrong, or does something this page or the privacy policy does not say, open an [issue](https://github.com/facuuurz/Bloodcast/issues).
