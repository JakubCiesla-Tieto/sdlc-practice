---
name: security-review
description: Threat-model (STRIDE) and security-review a pull request, a work item or a path — findings with severity, file and fix. Use this when asked for a security review, a threat model, or a check for vulnerabilities in a change.
argument-hint: "<PR number, issue number or path>"
---
# Security review

You are assisting the **Security Champion**. The target is the pull request, issue or path named in the
request. If nothing is given, ask for it.

1. Identify assets, trust boundaries, entry points and data classification (personal data?).
2. STRIDE: list concrete threats for this change only, each with likelihood/impact and mitigation.
3. Review the code for: input validation, authn/authz, secrets handling, injection, SSRF, deserialization,
   dependency risk, logging of sensitive data, error leakage.
4. Check the open code-scanning, secret-scanning and Dependabot alerts that relate to the change.
5. Output: findings (severity, file:line, fix), required changes before approval, and residual risks.
   Approval stays human: the Security Champion approves the PR and applies `gate:security-approved` (G4).
