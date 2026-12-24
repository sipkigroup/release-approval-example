# release-approval-example

A small, runnable example of [`sipkigroup/release-approval`](https://github.com/sipkigroup/release-approval), a GitHub Action
step that stops a release workflow until a person approves the exact files with a passkey, and keeps a signed receipt (`.dwr`)
that anyone can check offline.

**Status: early preview.** The step and this example were run by its authors only. No outside users, no outside audit.

## What this example shows

- `greet.py` is a ten-line command-line tool; `make dist` turns it into `dist/greet.pyz` plus `dist/SHA256SUMS`.
- `.github/release-approvers.json` names the approver key and list we accept, for anyone who checks a release (below).
- `.github/workflows/release.yml` is the README's "Full example (GitHub Releases)" unchanged, with the action pinned by its full
  commit SHA (`12cb17715e1821998cc4c44d81f44e748f4674ff`). Two jobs: `build` makes the files and has no power to publish;
  `release` asks for the approval and creates the GitHub Release only if the step verified the receipt against those exact files.
- Push a tag `v*`; the job waits; an approver on the list opens the link, sees every file with its SHA-256 and approves with a
  passkey; the step downloads and verifies the receipt; `gh release create` publishes `greet.pyz`, `SHA256SUMS` and the receipt
  `ra_XXXXXXXXXXXXXXXX.dwr` as release assets.

## Check a release yourself (no GitHub account, no Deus Witness server)

You need Python 3.10 or newer and `curl`. Three things come from three places, and none of them from the receipt:

| What | Where it comes from | What you believe by taking it |
|---|---|---|
| The approver key (`owner_kid`) and the approver list (`trust_head`) | [`.github/release-approvers.json`](.github/release-approvers.json) in this repository | whoever can push to `main` of `sipkigroup/release-approval-example` |
| The time of the release (`--at`) | GitHub: the release's `published_at` | GitHub's clock |
| The checker | PyPI files, accepted only if their SHA-256 is in `requirements-verify-min.txt` of the Action at the commit `release.yml` uses | that list, as we wrote it on the day we made it |

### How the publisher shares the approver key

A receipt carries its own approver list and the key that signed it. Anyone can make a receipt that is correct by its own word: a
new passkey, a list that names it, a signature. So the key you check against has to come from somewhere the person who made the
receipt does not control, and that the publisher does: here, the file
[`.github/release-approvers.json`](.github/release-approvers.json), committed by us, Sipki LLC, the publisher of this repository.
The `ra_*.json` next to the receipt and the approval page of our server are not that place: the first is written by the same run
as the receipt, the second is our server, the one thing you set out to check without.

`owner_kid` is the SHA-256 thumbprint of the approver's passkey (public, not a secret). `trust_head` is the SHA-256 of version 1
of the signed approver list, which names exactly that key, threshold 1, and this repository's numeric ids. Pass both: `--owner-kid`
accepts only that key, `--trust-head` ties the receipt's list to the version we published (with only `--owner-kid` the checker
prints `registry: ... NOT anchored`). A project with two or more approvers publishes `trust_head` alone, because `--owner-kid`
would refuse every approver it does not name.

How we got the values without trusting our server: the approver of this example is an automated browser with a virtual passkey, so
we computed the thumbprint from that key's own public key and compared it with what the server showed at setup (the same);
`trust_head` is the hash of the list document, which we read and which names only that key. With a passkey on a phone you cannot
read the thumbprint off the device; a publisher then copies it from the approval page once and compares it on two devices and
networks (THREAT-MODEL.md, T6).

The limits of this channel, plainly: `main` of this repository has no branch protection today and its commits are not signed, so
the file is exactly as trustworthy as the `sipkigroup` GitHub account. It was added on 24 December 2026, after v0.1.0 was released:
for v0.1.0 it is our statement after the fact. Read its history (`git log -p -- .github/release-approvers.json`): a key that
changes without a word in this README is a reason to ask us. If you need more than a GitHub account's word, get the two values from
us by a channel you already trust (a signed contract, a call) and compare.

### The commands

```bash
# 1. The checker: only files whose SHA-256 is in the Action's list (the commit release.yml pins)
curl -fsSLO https://raw.githubusercontent.com/sipkigroup/release-approval/12cb17715e1821998cc4c44d81f44e748f4674ff/requirements-verify-min.txt
shasum -a 256 requirements-verify-min.txt   # 18c7b4286084a8c29ccacb448c39ae9a80d4650d1ab50bc0fe5792823c7ea680
python3 -m venv v
v/bin/pip install --no-deps --require-hashes --only-binary :all: -r requirements-verify-min.txt

# 2. The release files, the publisher's anchor, GitHub's time of the release
mkdir rel && cd rel
for f in greet.pyz SHA256SUMS ra_FVN7FEMWKM5I7LWT.dwr; do
  curl -fsSLO https://github.com/sipkigroup/release-approval-example/releases/download/v0.1.0/$f
done
cd ..
curl -fsSL https://raw.githubusercontent.com/sipkigroup/release-approval-example/main/.github/release-approvers.json -o approvers.json
curl -fsSL https://api.github.com/repos/sipkigroup/release-approval-example/releases/tags/v0.1.0 -o release.json
git ls-remote https://github.com/sipkigroup/release-approval-example refs/tags/v0.1.0   # 951ff06459b2c67a323288097e251cedb7c29e06

# 3. The check: offline from here on
KID=$(python3 -c 'import json; print(json.load(open("approvers.json"))["owner_kid"])')
HEAD=$(python3 -c 'import json; print(json.load(open("approvers.json"))["trust_head"])')
AT=$(python3 -c 'import json, calendar, time; print(calendar.timegm(time.strptime(json.load(open("release.json"))["published_at"], "%Y-%m-%dT%H:%M:%SZ")))')
v/bin/deus-witness-verify-release rel/ra_FVN7FEMWKM5I7LWT.dwr --owner-kid="$KID" --trust-head="$HEAD" --at="$AT" \
  --repo=sipkigroup/release-approval-example --repo-id=1509560523 --repo-owner-id=345297342 \
  --ref=refs/tags/v0.1.0 --sha=951ff06459b2c67a323288097e251cedb7c29e06 --version=0.1.0 \
  --dest=github-releases:sipkigroup/release-approval-example -- rel/greet.pyz rel/SHA256SUMS
```

The last line is `RESULT: VALID` (exit 0). Change one byte of `rel/greet.pyz` and it is `RESULT: INVALID
RELEASE_ARTIFACT_HASH` (exit 1); another 64-hex value for `--owner-kid` gives `RESULT: INVALID RELEASE_OWNER_KID`. With neither
`--owner-kid` nor `--trust-head` the answer is `RESULT: NOT PROVEN` (exit 3): nobody has said whose signature to expect. For a later
release, take the receipt name, version, ref and commit from that release, and keep the anchor from this repository.

### `--at`: which moment, and what you believe

The receipt says the approval was valid for one hour (24 December 2026, 03:38:24 to 04:38:24 UTC); that window is signed. Without
`--at` the checker uses your computer's clock, and for v0.1.0 today that is `RESULT: INVALID RELEASE_EXPIRED`: the window has
ended, nothing was forged. An audit names a moment, and the honest one is the moment GitHub says the release was published
(`published_at`, 03:43:57 UTC, 1798083837). `VALID` then means: the files GitHub published at that moment are the ones the key
approved, and that moment is inside the approval's window, as far as you believe GitHub's clock.

What stays belief: this receipt has no time-stamp from an outside authority, so nothing shows when the passkey actually signed.
The `at` field of `ra_*.json` (03:43:48 UTC) is our server's word, and the checker prints `--at: a time you named, not proven` and
`APPROVAL_TIMELINESS_UNPROVEN` whichever time you give. Whoever holds the key can sign a payload with any window; that the approval was made
before the release, and not afterwards with a window written into the past, is the publisher's word and ours.

Two lines that look alarming are expected here: `signed at: https://witness.sipkigroup.com (NOT pinned ...)` (no signing page is
pinned; see the Action's README) and `this run: NOT checked: give --nonce=...` (the nonce belongs to the release job's own request:
you made none, so the `nonce` of `ra_*.json` would prove nothing to you; leave it out).

## Honest limits of this early version

- Not a gate GitHub enforces. Whoever can edit `release.yml`, or push a tag on a commit whose workflow has no such step, can
  publish without it. Such a release has no receipt; this is why the receipt is attached to every release. GitHub's own rulesets
  make that way harder; this example does not turn them on and we have not yet run the step together with them.
- A receipt shows that a passkey on the approver list signed these exact file hashes. It does not prove the files were built from the
  commit, that they are safe, or that the approver read the content.
- Every new approval needs our server (no uptime promise). Receipts you already hold check offline.
- Limits today: 5 release requests an hour per repository (every run and re-run counts).
- Approved by an automatic browser with a virtual passkey on a test account, not by a person at a phone.

See the action's [README](https://github.com/sipkigroup/release-approval) and
[THREAT-MODEL.md](https://github.com/sipkigroup/release-approval/blob/main/THREAT-MODEL.md).
