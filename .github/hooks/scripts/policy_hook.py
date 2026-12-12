#!/usr/bin/env python3
import json
import re
import sys
from typing import Any


def deep_find(value: Any, target_keys: set[str], found: list[Any]) -> None:
    if isinstance(value, dict):
        for key, item in value.items():
            if key in target_keys:
                found.append(item)
            deep_find(item, target_keys, found)
    elif isinstance(value, list):
        for item in value:
            deep_find(item, target_keys, found)


def json_out(payload: dict[str, Any]) -> None:
    sys.stdout.write(json.dumps(payload))


raw = sys.stdin.read()

try:
    data = json.loads(raw) if raw.strip() else {}
except json.JSONDecodeError:
    data = {}


def normalize(value: Any) -> Any:
    # The extension payload JSON-stringifies nested values (e.g. parameters);
    # parse those back so deep_find can see through them.
    if isinstance(value, str):
        stripped = value.strip()
        if stripped.startswith("{") or stripped.startswith("["):
            try:
                return normalize(json.loads(stripped))
            except json.JSONDecodeError:
                return value
        return value
    if isinstance(value, dict):
        return {key: normalize(item) for key, item in value.items()}
    if isinstance(value, list):
        return [normalize(item) for item in value]
    return value


data = normalize(data)

event_candidates: list[Any] = []
deep_find(data, {"hookEventName", "eventName"}, event_candidates)
# Prefer the event name passed by the hook wrappers as argv[1]; fall back to the
# payload. Case is normalized so every wrapper/payload shape matches.
event_name = sys.argv[1] if len(sys.argv) > 1 else ""
if not event_name:
    event_name = next((str(item) for item in event_candidates if item), "")
event_name = event_name.strip().lower()

tool_candidates: list[Any] = []
deep_find(data, {"toolName", "tool_name", "recipient_name"}, tool_candidates)
tool_name = next((str(item) for item in tool_candidates if item), "")

command_candidates: list[Any] = []
deep_find(data, {"command", "commands"}, command_candidates)
commands: list[str] = []
for item in command_candidates:
    if isinstance(item, str):
        commands.append(item)
    elif isinstance(item, list):
        for entry in item:
            if isinstance(entry, str):
                commands.append(entry)
            elif isinstance(entry, dict) and entry.get("command"):
                commands.append(str(entry["command"]))
combined_commands = "\n".join(commands)

path_candidates: list[Any] = []
deep_find(data, {"filePath", "path", "filePaths"}, path_candidates)
paths_text = raw + "\n" + "\n".join(str(item) for item in path_candidates)


def pretool_response(reason: str) -> None:
    json_out(
        {
            "hookSpecificOutput": {
                "hookEventName": "PreToolUse",
                "permissionDecision": "ask",
                "permissionDecisionReason": reason,
            }
        }
    )


if event_name == "pretooluse":
    terraform_execution = re.search(
        r"(^|\s)terraform\s+(apply|destroy|import|state\s+rm|force-unlock)($|\s)",
        combined_commands,
        re.IGNORECASE,
    )
    kubectl_execution = re.search(
        r"(^|\s)kubectl\s+(apply|delete|patch|replace|rollout\s+restart|scale)($|\s)",
        combined_commands,
        re.IGNORECASE,
    )
    argocd_execution = re.search(
        r"(^|\s)argocd\s+app\s+(sync|delete|create|set)($|\s)",
        combined_commands,
        re.IGNORECASE,
    )
    workflow_dispatch = re.search(
        r"(^|\s)gh\s+workflow\s+run($|\s)",
        combined_commands,
        re.IGNORECASE,
    )

    if terraform_execution:
        pretool_response(
            "Terraform apply-style commands change deployed infrastructure or state. Confirm the target environment and user intent before proceeding."
        )
        sys.exit(0)

    if kubectl_execution:
        pretool_response(
            "kubectl mutation commands can change a live cluster. Confirm the target cluster, namespace, and user intent before proceeding."
        )
        sys.exit(0)

    if argocd_execution:
        pretool_response(
            "ArgoCD app mutation commands can change live sync behavior. Confirm the target application, cluster, and user intent before proceeding."
        )
        sys.exit(0)

    if workflow_dispatch:
        pretool_response(
            "Manual workflow dispatch can trigger deployment behavior. Confirm the intended workflow and target before proceeding."
        )
        sys.exit(0)

    git_history_mutation = re.search(
        r"(^|[\s;&|])git\s+(?:"
        r"commit|push|pull|merge|rebase|revert|cherry-pick|am|filter-branch|filter-repo"
        r"|reset\s+\S"
        r"|tag\s+(?!-l\b|--list\b|-n\b|--contains\b)\S"
        r")",
        combined_commands,
        re.IGNORECASE,
    )

    if git_history_mutation:
        pretool_response(
            "Git history mutations are blocked by the repository never-commit policy. Agents must not run git commit, push, pull, merge, rebase, revert, cherry-pick, am, filter-branch/filter-repo, reset (with arguments), or tag creation/deletion. Read-only inspection (git log, git status, git diff, git show, git branch, git tag -l, git fetch, git reflog, bare git reset) is allowed. The user performs all history operations manually from their own terminal."
        )
        sys.exit(0)

if event_name == "posttooluse":
    terraform_touched = tool_name in {"functions.apply_patch", "functions.create_file"} and re.search(
        r"\.iac/terraform/.*\.tf|\.tfvars\b",
        paths_text,
        re.IGNORECASE,
    )
    workflow_touched = tool_name in {"functions.apply_patch", "functions.create_file"} and re.search(
        r"\.github/workflows/.*\.(yml|yaml)\b",
        paths_text,
        re.IGNORECASE,
    )
    k8s_touched = tool_name in {"functions.apply_patch", "functions.create_file"} and re.search(
        r"\.iac/k8s/.*\.(yml|yaml)\b|\.iac/argocd/.*\.(yml|yaml)\b",
        paths_text,
        re.IGNORECASE,
    )
    artifact_touched = tool_name in {"functions.apply_patch", "functions.create_file"} and re.search(
        r"\.observability/.*\.(json|ndjson)\b|\.ai/models/.*Modelfile\b|\.drawio(\.svg)?\b",
        paths_text,
        re.IGNORECASE,
    )
    readme_touched = tool_name in {"functions.apply_patch", "functions.create_file"} and re.search(
        r"README\.md\b",
        paths_text,
        re.IGNORECASE,
    )

    messages: list[str] = []
    if terraform_touched:
        messages.append(
            "Terraform files changed. Before finishing, account for `terraform fmt -recursive .iac/terraform` and, when practical, `terraform validate` from `.iac/terraform/`. Also review workflow/backend alignment if environment or state settings changed."
        )
    if workflow_touched:
        messages.append(
            "Workflow files changed. Review trigger filters, reusable workflow inputs, secrets, variables, working directory, and deployment guards before finishing."
        )
    if k8s_touched:
        messages.append(
            "Kubernetes or ArgoCD files changed. Review Kustomize composition, namespace and secret references, sync-wave ordering, application path, and destination alignment before finishing."
        )
    if artifact_touched:
        messages.append(
            "Platform artifact files changed. Preserve exported or generated structure where practical, and review README or diagram/dashboard alignment if operator-facing behavior changed."
        )
    if terraform_touched and not readme_touched:
        messages.append(
            "If the infrastructure change affects prerequisites, supported resources, or operator workflow, review `README.md` for drift before finishing."
        )
    if (k8s_touched or artifact_touched) and not readme_touched:
        messages.append(
            "If the platform ops change affects bootstrap, observability, architecture, or operator workflow, review `README.md` for drift before finishing."
        )

    if messages:
        json_out({"systemMessage": "\n".join(messages)})
        sys.exit(0)

json_out({})
