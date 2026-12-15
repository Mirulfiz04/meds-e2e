# MEDS end-to-end tests

Mobile UI tests for [MEDS](https://github.com/Mirulfiz04/MEDS), a Flutter app, written with
[Maestro](https://maestro.mobile.dev) and run on a cloud Android emulator by GitHub Actions.

```mermaid
flowchart LR
  A[MEDS branch or fork PR] --> B[calls e2e.yml in this repo]
  B --> C[build APK from that code]
  C --> D[run Maestro flows on an Android emulator]
  D --> E[result on the MEDS commit and PR]
```

- **Page Object Model:** every selector is in `elements/pages.js`.
- **Reusable workflow:** `.github/workflows/e2e.yml`; the app repo needs only a few lines.
- **Tagged flows:** `smoke`, `auth`, `destructive`.
- **Fail fast:** `maestro check-syntax` runs before the app is built.
- **Reports:** each run uploads `maestro-report` (HTML and failure screenshots for the signed-out flows).
  When any flow fails, the job log lists the labels that were on screen.
- **Runs:** see [the MEDS Actions tab](https://github.com/Mirulfiz04/MEDS/actions/workflows/maestro.yml); this repo has none of its own.

**Status:** all six flows pass in CI, and a failed flow fails the run.
All runs share one test account, so no flow deletes data; the test sessions pile up there.
Signed-in flows upload no screenshots, because the artifact is public and can show the typed email.

## Flows

| Flow | What it checks |
|---|---|
| `flows/login_negative.yaml` | Empty and malformed input, unknown account stays on Login |
| `flows/register_validation.yaml` | Registration form errors (creates no account) |
| `flows/login.yaml` | Sign in, land on Home |
| `flows/tabs.yaml` | Home, History, Insights, Profile navigation |
| `flows/logout.yaml` | Scroll to the end, Log Out, confirm |
| `flows/camera_only_session.yaml` | Camera-only session start to stop, session appears in History; then one tap on Live starts a session by itself |

`common/` holds shared steps. To add a flow: put its selectors in `elements/pages.js`, add
`flows/<name>.yaml`, and add `<name>` to the list in `ci.sh`. Not automated: ESP32, smartwatch, voice, emotion accuracy,
push notifications, email export.

## Use it from the app repo

```yaml
jobs:
  maestro:
    uses: Mirulfiz04/meds-e2e/.github/workflows/e2e.yml@main
    secrets:
      MAESTRO_TEST_EMAIL: ${{ secrets.MAESTRO_TEST_EMAIL }}
      MAESTRO_TEST_PASSWORD: ${{ secrets.MAESTRO_TEST_PASSWORD }}
```

Signed-in flows need those two secrets. The session flow also needs the variable
`MAESTRO_DEDICATED_ACCOUNT=yes`, which **adds a session to that account** on every run.

## Rules

- **Credentials never go in files.** Use a **dedicated test account**, not a personal one.
  Maestro stores run variables in plain text under `~/.maestro/tests/`.
- The flows run against the app's **live backend**; every session is a real row.

## Run locally (PowerShell)

Needs an Android emulator or phone with the app installed, the Maestro CLI and `adb`.
`APP_ID` is the `applicationId` of the installed build.

Signed-out flows:

```powershell
maestro test . --include-tags=smoke -e APP_ID=<applicationId>
```

One signed-in flow:

```powershell
maestro test -e APP_ID=<applicationId> -e TEST_USER_EMAIL=$env:TEST_USER_EMAIL -e TEST_USER_PASSWORD=$env:TEST_USER_PASSWORD flows/login.yaml
```

`ci.sh` is for CI only: it expects to sit in `e2e/maestro` inside an app checkout.

## Known limits

- `camera_only_session.yaml` uses two fixed waits because those screens show no text to wait on.
- The results page after "End Session" is not asserted; the flow checks History instead.
