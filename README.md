# release-approval-example

A small, runnable example of [`sipkigroup/release-approval`](https://github.com/sipkigroup/release-approval), a GitHub Action
step that stops a release workflow until a person approves the exact files with a passkey, and keeps a signed receipt (`.dwr`)
that anyone can check offline.

**Status: early preview.** The step and this example were run by its authors only. No outside users, no outside audit.

## What this example shows

- `greet.py` is a ten-line command-line tool; `make dist` turns it into `dist/greet.pyz` plus `dist/SHA256SUMS`.
- `.github/workflows/release.yml` is the README's "Full example (GitHub Releases)" unchanged, with the action pinned by its full
  commit SHA (`12cb17715e1821998cc4c44d81f44e748f4674ff`). Two jobs: `build` makes the files and has no power to publish;
  `release` asks for the approval and creates the GitHub Release only if the step verified the receipt against those exact files.
- Push a tag `v*`; the job waits; an approver on the list opens the link, sees every file with its SHA-256 and approves with a
  passkey; the step downloads and verifies the receipt; `gh release create` publishes `greet.pyz`, `SHA256SUMS` and the receipt
  `ra_XXXXXXXXXXXXXXXX.dwr` as release assets.

## Check a release yourself (no GitHub, no Deus Witness server)

You need Python 3.10 or newer, the release assets, and the approver's key ID (`DW_OWNER_KID`, the public ID of the approver's
signing passkey). Take that ID from where you trust it (this repository's variable `DW_OWNER_KID`, or the approver directly), not
from the receipt.

```bash
python3 -m venv v && v/bin/pip install deus-witness          # contains deus-witness-verify-release
gh release download v0.1.0 -R sipkigroup/release-approval-example -D rel
v/bin/deus-witness-verify-release rel/ra_XXXXXXXXXXXXXXXX.dwr --owner-kid=<DW_OWNER_KID> \
  --nonce=<nonce> --repo=sipkigroup/release-approval-example --repo-id=1509560523 --repo-owner-id=345297342 \
  --ref=refs/tags/v0.1.0 --sha=<commit of the tag> --version=0.1.0 \
  --dest=github-releases:sipkigroup/release-approval-example -- rel/greet.pyz rel/SHA256SUMS
```

The nonce, the commit and the approval time are in the `ra_XXXXXXXXXXXXXXXX.json` that sits next to the receipt in the
release assets (the run's log prints the whole command). The last line is `RESULT: VALID` (exit 0) or `RESULT: INVALID <reason>`
(exit 1). Change one byte of `greet.pyz` and it prints `RESULT: INVALID RELEASE_ARTIFACT_HASH`. `--at=<unix time of the
approval>` (the `at` field of the json) is optional: it checks the receipt as at that moment. Without `--owner-kid` the answer
is `NOT PROVEN`, not `VALID`: nobody has said whose signature to expect.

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
