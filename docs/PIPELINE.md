# CI and Android build pipeline

GitHub Actions runs repository checks and exports Android APKs using the checked-in [Android export preset](../export_presets.cfg). Each workflow is linked below.

| Event | Checks and build |
| --- | --- |
| Pull request or push to a branch other than `staging` | [Pre-commit](../.github/workflows/pre-commit.yaml) runs repository hooks with `GUT-unit-tests` skipped. [Godot Tests](../.github/workflows/tests.yaml) imports the project and runs GUT suites in `tests/unit/`, `tests/integration/`, and `tests/end-to-end/`. |
| Push to `staging` | The [staging workflow](../.github/workflows/build-on-staging.yaml) calls both checks and starts the debug APK export after both succeed. |
| Push to `main` | The [release workflow](../.github/workflows/build-on-main.yaml) exports a signed release APK. The push also triggers the two standalone checks, which run independently of the release export. |

## Android artifacts

Both export workflows use Godot 4.7.2 with export templates, Java 17, and the runner's Android SDK. They import the project, export using the `Android` preset, and verify the APK signature with Android Build Tools 35.0.1 before uploading.

| Branch | Artifact name | Signing configuration |
| --- | --- | --- |
| `staging` | `staging-apk-<commit SHA>` | The optional `STAGING_DEBUG_KEYSTORE_BASE64` secret supplies a persistent debug key with alias `androiddebugkey` and password `android`. Without the secret, the workflow generates a fresh key for that run. |
| `main` | `release-apk-<commit SHA>` | Requires `ANDROID_RELEASE_KEYSTORE_BASE64`, `ANDROID_RELEASE_KEY_ALIAS`, and `ANDROID_RELEASE_KEYSTORE_PASSWORD`. |

Download available artifacts from the corresponding workflow run in GitHub Actions.

## Local verification

After importing the project in Godot, run the project's custom test launcher from the repository root with the path to your Godot executable.

```sh
python tools/run_tests.py --godot /path/to/godot
```

The local launcher uses its own test registry. The GitHub Actions test workflow runs the GUT suites listed above. See the [testing guidelines](../.agents/testing-guidelines.md) for local verification and log locations.
