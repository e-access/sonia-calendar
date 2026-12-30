# TestFlight

The [TestFlight workflow](../.github/workflows/testflight.yml) builds `main` on a GitHub-hosted Mac, signs the app and uploads it for internal testers. It starts only by hand. A build lasts 90 days.

The setup follows Cooking Copilot: team `KR23P9ZWKW`, a bundle id under `com.firstacl`, fastlane, and the distribution certificate from the private repository `e-access/ios-certificates`. Two things differ, because this repository is public:

- The build does not run on the self-hosted Mac, where a pull request could run its own code.
- The credentials are secrets of an environment that accepts only `main`, not repository secrets.

## Set up once

1. **Bundle id.** In the [Apple developer portal](https://developer.apple.com/account/resources/identifiers/list), register the App ID `com.firstacl.sonia` (explicit, no extra capabilities).
2. **App record.** In [App Store Connect](https://appstoreconnect.apple.com/apps), add a new iOS app with that bundle id. The name must be unique on the App Store. If Sonia is taken, use a longer one there, such as Sonia Pet Health: the phone still shows Sonia under the icon, because that name comes from the app.
3. **Testers.** In the app's TestFlight tab, create an internal group with automatic distribution on, and add yourself.
4. **Environment.** In the [repository's environments](https://github.com/e-access/sonia-calendar/settings/environments), create `testflight`. Under deployment branches, choose selected branches and add `main`.
5. **Secrets.** Add these to that environment:

| Secret | Where it comes from |
| --- | --- |
| `ASC_KEY_ID` | [App Store Connect, Users and Access, Integrations](https://appstoreconnect.apple.com/access/integrations/api): the id of a team key with the App Manager role. A key of its own for this app can be revoked without stopping other apps |
| `ASC_ISSUER_ID` | The same page, above the list of keys. It is the same for every key of the team |
| `ASC_KEY_CONTENT` | The whole `.p8` file of that key, with its BEGIN and END lines. Apple offers the download once |
| `MATCH_PASSWORD` | The password that Cooking Copilot uses for the certificates repository, from the password vault |
| `MATCH_DEPLOY_KEY` | The private half of a new SSH key. Create it with `ssh-keygen -t ed25519 -N "" -f sonia_match`, add `sonia_match.pub` as a read-only [deploy key of ios-certificates](https://github.com/e-access/ios-certificates/settings/keys), and paste the file `sonia_match` here. Then delete both files |

## Send a build

Open [Actions, TestFlight](https://github.com/e-access/sonia-calendar/actions/workflows/testflight.yml), choose Run workflow on `main`, and pick a lane:

- `check` tests the credentials, the app record and signing. It creates the provisioning profile if there is none. It does not build.
- `internal` builds and uploads. The build number is the latest one on TestFlight plus one.

The version is `MARKETING_VERSION` in [App/project.yml](../App/project.yml).
