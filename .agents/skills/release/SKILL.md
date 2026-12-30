---
name: release
description: Cut an AlDol Flutter release. Use when the user asks to release a stable version or prerelease, or publish a GitHub Release.
---

Release one app version from the default branch. Stop at the first failed check and report the blocker and any completed actions. Keep hooks enabled and published tags immutable. Ship corrections under a new version.

### 1. Verify the source and destination

Run from the repository root.

```bash
git remote get-url origin
git remote get-url --push origin
git ls-remote --symref origin HEAD
git fetch --tags origin
git branch --show-current
git status --porcelain
gh auth status
```

Derive `branch` from the remote HEAD and `repo` (OWNER/REPO) from origin. Verify both URLs target the same GitHub repository. If origin is missing, ask for the intended destination. Leave remote configuration unchanged.

**Ready when** the current branch matches `branch`, the worktree is clean, `git rev-list --left-right --count HEAD...origin/"$branch"` returns two zeros, and `gh repo view "$repo"` succeeds. Record the base SHA.

### 2. Draft the release

Read `pubspec.yaml` and `pubspec.lock`. List `git tag --merged HEAD --list 'v*' --sort=-v:refname`. Select the highest reachable app tag by SemVer precedence, including prereleases. Tags omit Flutter's numeric build suffix.

- **First release** — propose the manifest version and build number. Review all history with `git log --format='%H %s%n%b'`.
- **Later releases** — review `git log "$previous"..HEAD --format='%H %s%n%b'` and the corresponding diff. Stop on an empty range. Increment the highest build number in the manifest or prior releases. Honor any higher build number required for Android distribution.
- **Version choice** — honor an explicit version or bump. Otherwise use the highest Conventional Commit signal, including scoped subjects. A breaking footer or `!` bumps major (minor during 0.x), `feat` bumps minor, everything else bumps patch. Promote 0.x to 1.0.0 only on request. For a prerelease append e.g. `-rc.1` or increment the current series. For stable promotion remove the suffix and summarize changes since the last stable release, including prerelease work.

Draft a dated Keep a Changelog section with the version, build number, and GitHub compare link from the summary baseline to the proposed tag (omit for initial history). Group user-visible changes under Breaking Changes, Features, Fixes, Performance and Migrations as applicable. Inspect Drift schema and upgrade changes for effects on stored records and pending offline sync. Describe any required backend compatibility separately from app versioning.

**Ready when** every user-facing change is covered, the version advances past any prior release, and the proposed `tag` (e.g. `v1.2.0`) is absent from both `git tag --list "$tag"` and `git ls-remote --tags origin "refs/tags/$tag"`.

### 3. Verify the candidate

Read `docs/agents/android.md` and `lib/core/config/app_config.dart`. Require configured release signing and a confirmed HTTPS production `API_BASE_URL`. Keep credentials private. Set `version` to the proposed SemVer without v and `build` to the numeric build number. Flutter overrides let the signed APK use the proposed version before editing the manifest.

```bash
flutter pub get --enforce-lockfile
flutter gen-l10n
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter build apk --release --build-name="$version" --build-number="$build" \
  --dart-define="API_BASE_URL=$API_BASE_URL" --dart-define=USE_MOCK_AUTH=false
git status --porcelain
```

**Ready when** all commands succeed, analysis reports no issues, tests pass, English and Indonesian ARB message keys match, the signed APK exists and the worktree remains clean. Resolve failures separately before restarting.

### 4. Obtain approval

Show the target repository, branch, base SHA, version and build rationale, full changelog section and exact actions below. The APK stays local. Publication covers GitHub release notes only.

**Proceed only when** the user explicitly approves this plan. Recheck changed inputs and obtain fresh approval for revisions. Repeat preflight and tag availability checks before editing. Restart if the base SHA changed.

### 5. Commit and tag

Set only the root `version:` in `pubspec.yaml` to `VERSION+BUILD`. Insert the approved entry above older releases in `CHANGELOG.md`, preserving any Unreleased section. Create the file with a `# Changelog` heading if absent. Save that exact entry to a temporary `notes` file outside the worktree.

```bash
git add -- pubspec.yaml CHANGELOG.md
git diff --cached --check
git diff --cached
git status --porcelain
```

Require exactly the approved changes. The first release may leave the manifest unchanged. Follow the repository's caveman-commit guidance with this release subject.

```bash
git commit -m "chore(release): $tag"
git tag -a "$tag" -m "$tag"
```

**Ready when** the commit has the recorded parent, expected subject and approved diff, the worktree is clean, `git cat-file -t "$tag"` returns `tag`, and `git rev-parse "$tag^{commit}"` matches HEAD.

### 6. Publish and verify

```bash
git push --atomic origin "HEAD:refs/heads/$branch" "refs/tags/$tag"
git ls-remote origin "refs/heads/$branch" "refs/tags/$tag" "refs/tags/$tag^{}"
```

Verify the branch and peeled tag match the release SHA and the remote tag object matches the local one. Add `--prerelease` to the create command for prerelease versions.

```bash
gh release create "$tag" --repo "$repo" --verify-tag --title "$tag" --notes-file "$notes"
gh release view "$tag" --repo "$repo" --json url,tagName,isPrerelease,body
```

Clean up the temporary notes file on exit. If publication is interrupted, inspect remote refs and GitHub before retrying. Resume only missing approved actions for the verified commit and tag. Recover notes from the tagged changelog.

**Done when** the published tag, prerelease flag and notes match the plan. Report the release URL, tag, build number and commit SHA.
