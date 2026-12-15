# Security Policy

## Supported versions

Security fixes target the current `main` branch and, when practical, the latest
[GitLab release](https://gitlab.com/aa22396584/telltale/-/releases). Older
builds may remain vulnerable and are not supported.

## Report a vulnerability privately

Open a
[confidential GitLab issue](https://gitlab.com/aa22396584/telltale/-/issues/new?issue[confidential]=true)
— the link pre-ticks **This issue is confidential**; check the box is still
ticked before you submit, because an unticked issue is public. If you cannot
use GitLab, email the maintainer at
**aa22306546@hotmail.com** (or via the
[aa22396584 GitLab profile](https://gitlab.com/aa22396584)) before publishing details.

Include the affected version or commit, platform, impact, reproduction steps,
and the smallest redacted evidence needed to verify the issue. Allow reasonable
time for triage and remediation before public disclosure.

Never put the following in a public issue, discussion, pull request, or log:

- secrets, access tokens, or private keys;
- a raw VIN or a complete diagnostic transcript;
- signing keys, keystores, passwords, or signing configuration;
- personal device identifiers that are not needed to reproduce the issue.

For an ordinary bug with no security or privacy impact, use the public
[issue tracker](https://gitlab.com/aa22396584/telltale/-/issues) after removing
sensitive vehicle and device data. The Codeberg and GitHub copies are mirrors;
reports are handled on GitLab.

## Safety boundary

Security review reduces software risk; it does not certify an adapter, vehicle,
diagnosis, or repair. Telltale provides no safety guarantee. Do not operate the
app while driving, and do not rely on a result as proof that a vehicle is safe.
