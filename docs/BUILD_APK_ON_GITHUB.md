# How the APK was built on GitHub

## الخلاصة بالدارجة (summary in Darija)

الحاسوب ما فيهش Android SDK. بلا ما نثبتوه، كتبنا ملف واحد فالمشروع كيقول لـ GitHub: "ملي ندير push، خد حاسوب نقي، ثبت Java و Flutter، دير الفحوص، بني APK، وخليه ليا نهبطو". هاد الخدمة سميتها GitHub Actions.

## The idea

GitHub Actions lends you a fresh computer (a "runner") each time something happens in your repository. You describe the work in a YAML file. GitHub runs it and keeps the files you ask it to keep (an "artifact").

```text
git push  ->  GitHub reads .github/workflows/build-apk.yml
          ->  a clean Ubuntu runner starts
          ->  installs Java 17 and Flutter 3.50.1
          ->  format check, analyze, tests
          ->  flutter build apk --release
          ->  uploads the APK files
you       ->  download them
```

## The file, piece by piece

The whole file is [.github/workflows/build-apk.yml](../.github/workflows/build-apk.yml). The folder name matters: GitHub only reads workflows from `.github/workflows/`.

| Part | What it does |
|---|---|
| `name: build-apk` | The name shown in the Actions tab. |
| `on: push / pull_request / workflow_dispatch` | When it runs: a push to `main`, any pull request, or the "Run workflow" button. |
| `permissions: contents: read` | The job may read the code and nothing else. |
| `runs-on: ubuntu-latest` | Which kind of computer GitHub starts. |
| `timeout-minutes: 30` | Stops a stuck build. |
| `actions/checkout` | Copies your code onto the runner. |
| `actions/setup-java` | Installs Java 17, which the Android build needs. |
| `subosito/flutter-action` | Installs the Flutter version you name. The Android SDK is already on the runner. |
| `run:` lines | Ordinary terminal commands. If one fails, the job stops there. |
| `actions/upload-artifact` | Saves the APK files so you can download them. |

Pin the Flutter version. Without it, a new Flutter release can break a build that worked yesterday.

## The first real run

Run `46996055380` took 6 minutes 21 seconds:

| Step | Time |
|---|---|
| Install Flutter | 39 s |
| `flutter analyze` | 12 s |
| `flutter test` | 21 s |
| `flutter build apk --release` | 4 min 8 s |
| `flutter build apk --release --split-per-abi` | 21 s |

It produced one APK for each of three processor types and one universal APK. Most phones use `arm64-v8a` (about 20 MB). The universal file holds all three (about 59 MB).

## Do it yourself

1. Create `.github/workflows/build-apk.yml` in a Flutter project.
2. Commit and push:

```powershell
git add .github/workflows/build-apk.yml
```

```powershell
git commit -m "ci: build the release APK on GitHub Actions"
```

```powershell
git push
```

3. Watch it. On github.com open your repository, then **Actions**, then the newest run. From a terminal with the [GitHub CLI](https://cli.github.com):

```powershell
gh run list --limit 3
```

```powershell
gh run watch
```

4. Download the result. On the web, the **Artifacts** box is at the bottom of the run page, and you must be signed in. From a terminal, replace `RUN_ID` with the number from `gh run list`:

```powershell
gh run download RUN_ID -n arabic-poetry-apk -D apk
```

5. If a run fails, read only the failing step:

```powershell
gh run view RUN_ID --log-failed
```

To push a change that needs no new build, such as a text file, put `[skip ci]` in the commit message.

## Why build on GitHub

- **Nothing heavy on your PC.** A local Android build needs a JDK, the Android SDK and several gigabytes of disk.
- **A clean machine.** If it builds there, it does not depend on something that only exists on your computer.
- **Checks before every build.** A broken test stops the APK from being produced.
- **A history.** Each run is tied to one commit, so you know which code made which APK.
- **Cost.** GitHub does not charge for its standard runners on public repositories. Private repositories get a monthly free allowance.

## When to use it, and when not

| Use GitHub Actions when | Build on your own PC when |
|---|---|
| Your machine has no Android SDK or is slow | You are changing the UI and want hot reload |
| You want an APK for testing or for a reviewer | You need to debug on a connected phone |
| A team shares the project | You have no internet connection |
| You want proof that the code builds from zero | You cannot wait several minutes for a build |

## Limits of this setup

- **The APK is signed with a debug key.** Each run creates a new key, so Android refuses to install a newer build over an older one. Uninstalling the old app deletes its saved poems.
- **Artifacts expire** after 90 days by default.
- **It is not ready for the Play Store.** The store needs your own release key.

## Next step: sign with your own key (not set up yet)

Create the keystore once, on a machine that has Java, using the `keytool` command in the [README](../README.md). Keep a backup: if you lose it, you cannot update the installed app.

A keystore is a secret. Never commit it. Store it in the repository's secrets instead:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$PWD\android\app\upload-keystore.jks")) | gh secret set KEYSTORE_BASE64
```

```powershell
gh secret set KEY_PASSWORD
```

Then add this step before the build steps in the workflow:

```yaml
      - name: Restore the signing key
        env:
          KEYSTORE_BASE64: ${{ secrets.KEYSTORE_BASE64 }}
          KEY_PASSWORD: ${{ secrets.KEY_PASSWORD }}
        run: |
          echo "$KEYSTORE_BASE64" | base64 -d > android/app/upload-keystore.jks
          {
            echo "storePassword=$KEY_PASSWORD"
            echo "keyPassword=$KEY_PASSWORD"
            echo "keyAlias=upload"
            echo "storeFile=upload-keystore.jks"
          } > android/key.properties
```

`android/app/build.gradle.kts` already reads `key.properties`, so nothing else changes.
