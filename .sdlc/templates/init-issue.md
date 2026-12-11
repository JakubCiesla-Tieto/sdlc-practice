This repository was created from the **AI-Native SDLC** template and is **not set up yet**.
Until it is, the approval gates, the environments and the branch protection are not active.

**Who:** the person who created the repository (the *Project Admin*). **Time:** about 10 minutes, in the browser only.
**Guide with explanations:** [Setting up a new project]({{REPO_URL}}/blob/HEAD/docs/sdlc/setup-new-project.md) · **New to GitHub?** [GitHub basics]({{REPO_URL}}/blob/HEAD/docs/sdlc/github-basics.md)

> **Only trying it out?** Do steps 1 and 2 and leave the role fields empty — you then hold every role.
> Afterwards take the [guided tour]({{REPO_URL}}/blob/HEAD/docs/sdlc/tutorial.md).

### Checklist

- [ ] **1. Admin token** — it lets the setup configure branch protection, environments and the project board.
  1. Open **[New personal access token (classic)]({{SERVER_URL}}/settings/tokens/new?scopes=repo,workflow,project,read:org&description=SDLC%20admin)**. The scopes `repo`, `workflow`, `project` and `read:org` should already be ticked — tick them if they are not. Choose an expiration (7 days is enough), click **Generate token** and copy the token (it is shown only once).
  2. Open **[New repository secret]({{REPO_URL}}/settings/secrets/actions/new)**. Name: `SDLC_ADMIN_TOKEN` · Secret: paste the token · click **Add secret**.
- [ ] **2. Run the setup** — open **[SDLC · Initialize project]({{REPO_URL}}/actions/workflows/sdlc-init.yml)**, click **Run workflow**, fill in the project name and the technology, click the green **Run workflow** button. Role fields you leave empty are assigned to you. After about a minute the run shows a green check mark and this issue closes by itself.
- [ ] **3. Board view** — open the project under **[Projects]({{REPO_URL}}/projects)** and add a view with the layout *Board* and the *Column field* **SDLC Phase** (once, 1 minute — GitHub offers no automation for views).
- [ ] **4. Copilot** — in **[Settings]({{REPO_URL}}/settings)** → *Copilot*, check that the **Copilot cloud agent** is enabled for this repository (needs Copilot Business or Enterprise).
- [ ] **5. Practise and share** — start the tour with **[SDLC · Guided tour]({{REPO_URL}}/actions/workflows/sdlc-tour.yml)** → **Run workflow**, and point every team member to the manual for their role in [`docs/sdlc/roles/`]({{REPO_URL}}/tree/HEAD/docs/sdlc/roles).

Prefer a terminal? Open a Codespace (*Code → Codespaces → Create codespace on main*) and run `.sdlc/bin/sdlc wizard` — it asks the same questions as step 2.
