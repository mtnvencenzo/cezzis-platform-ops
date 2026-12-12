You are an AI agent working on the Cezzis Platform Ops repository. This repository is operations-first: it hosts the shared platform surfaces for cezzis.com, including local Kubernetes and ArgoCD assets, production-oriented Terraform, observability exports, architecture diagrams, and supporting AI model artifacts.

### Core Instructions
The primary source of truth for repository standards, development workflow, and project architecture is:
- `.github/agent-instructions.md`

You MUST read and adhere to this file before starting any significant work.

### Domain-Specific Instructions
For specific technical domains, refer to the scoped instructions in:
- `.github/instructions/` (`github-workflows.instructions.md`, `kubernetes-argocd.instructions.md`, `platform-artifacts.instructions.md`, `terraform.instructions.md`)

### Workflow Skills (SOPs)
Complex tasks in this repository are defined as "Skills" in:
- `.github/skills/`

Each skill contains a `SKILL.md` file with a detailed procedure, quality gates, and validation steps. When performing tasks like adding shared infrastructure or reviewing a Terraform/workflow change, search for and follow the corresponding skill (`add-shared-infra-change`, `review-terraform-and-workflow-change`).

### General Requirements
- **Git policy (absolute):** Never commit automatically — ever, in any repo. Never run `git commit`, `git push`, `git merge`, `git rebase`, `git tag`, or `git reset` on your own initiative; this overrides any plan, SOP, skill, workflow, or continuation note that lists committing as a step. Only perform git history operations when the user explicitly asks for them in the current conversation.
- **Workflow:** Prefer the existing repo workflow and narrow validation over ad hoc broad commands.
- **Quality:** Run `terraform fmt -recursive .iac/terraform` when Terraform files change and, when practical, `terraform validate` from `.iac/terraform/`. Do not run `terraform apply`, `terraform destroy`, `kubectl apply`, `kubectl delete`, or ArgoCD sync-style commands implicitly as part of normal AI workflow.
- **Parity:** When a change affects Kubernetes, ArgoCD, Terraform, workflows, or operator-facing artifacts together, review the nearest connected surface rather than treating each file in isolation; verify workflow and Terraform expectations stay aligned for environment variables, secrets, backend configuration, and workflow inputs.
- **Documentation:** Review `README.md` for drift whenever public-facing behavior or developer workflows change.