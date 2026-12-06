# CI and Android build pipeline

GitHub Actions runs repository checks and exports Android APKs using the checked-in [Android export preset](../export_presets.cfg).

| Event | Checks and build |
| --- | --- |
| Pull request or push to a branch other than `staging` | [Pre-commit](../.github/workflows/pre-commit.yaml) runs repository hooks with `GUT-unit-tests` skipped. [Godot Tests](../.github/workflows/tests.yaml) imports the project with Godot 4.7.2 and runs the GUT smoke suites in `tests/unit/`, `tests/integration/`, and `tests/end-to-end/`. |
| Push to `staging` | The [staging workflow](../.github/workflows/build-on-staging.yaml) calls both checks. After they pass, it exports a debug APK, uploads it as a workflow artifact, and attaches it to a GitHub prerelease. |
| Push to `main` | The [release workflow](../.github/workflows/build-on-main.yaml) calls both checks and calculates the next semantic version. It builds and publishes a signed APK after both checks pass and a new version tag is available. The push also triggers separate runs of both standalone checks. |

## Version tags

The main workflow uses Conventional Commits to calculate the next `vMAJOR.MINOR.PATCH` tag in a dry run. If no commit warrants a bump, it skips export and publication. After export, signature verification, and artifact upload succeed, the workflow creates the tag and GitHub release at the commit that produced the APK.

## Android artifacts

Both export workflows use Godot 4.7.2 with export templates, Java 17, and the runner's Android SDK. They import the project, export using the `Android` preset, and verify the APK signature with Android Build Tools 35.0.1 before uploading.

| Branch | Artifact name | Signing configuration |
| --- | --- | --- |
| `staging` | `sporefeld-staging-apk-<commit SHA>` | The optional `STAGING_DEBUG_KEYSTORE_BASE64` secret supplies a persistent debug key with alias `androiddebugkey` and password `android`. Without it, the workflow generates a fresh key for each run, so testers must uninstall a staging APK signed with a different key before installing the new one. |
| `main` | `sporefeld-release-apk-<version tag>` | Requires `ANDROID_RELEASE_KEYSTORE_BASE64`, `ANDROID_RELEASE_KEY_ALIAS`, and `ANDROID_RELEASE_KEYSTORE_PASSWORD`. |

Download the staging APK from its workflow run in GitHub Actions or from the GitHub prerelease. Staging calculates a semantic prerelease version from Git tags and commit history. For example, version `1.3.0-rc.0` uses the Git tag `v1.3.0-rc.0`, the artifact and release title `sporefeld-debug-1.3.0-rc.0`, and the APK filename `sporefeld-debug-1.3.0-rc.0.apk`.

Download the main APK from its workflow run or from the GitHub release with the same version tag. For example, release `v1.2.3` contains `sporefeld-release-v1.2.3.apk`, and the workflow artifact is named `sporefeld-release-apk-v1.2.3`.

Both builds use the Android package ID in the `Android` preset. Switching between staging and release requires uninstalling the installed build if their signing keys differ. The release tag controls the GitHub release and APK names. Android version metadata comes from the export preset.

## Local verification

After importing the project in Godot, run the project's custom test launcher from the repository root with the path to your Godot executable.

```sh
python tools/run_tests.py --godot /path/to/godot
```

The local launcher runs the tests registered in [tools/run_tests.py](../tools/run_tests.py). GitHub Actions runs the GUT smoke suites listed above. See the [testing guidelines](../.agents/testing-guidelines.md) for local verification and log locations.
