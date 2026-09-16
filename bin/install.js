#!/usr/bin/env node
"use strict";

const { spawnSync } = require("node:child_process");
const readline = require("node:readline");

const DEFAULT_REPO =
  process.env.SPRING_BOOT_KIT_REPO ||
  "https://github.com/hismaili-awesome-ai/software-agents-squad.git";
// Kit-neutral so one catalog serves every plugin in the repo, and a plugin's remote ref is
// identical to its local one (ADR-0001).
const MARKETPLACE = "software-factory";
const DEFAULT_PLUGIN = "spring-boot-team";
const PLUGINS = {
  "spring-boot-team": {
    reload: "its spring-* agents, and /spring-feature and /spring-audit",
    permissions: [
      '"Bash(./mvnw:*)", "Bash(mvn:*)", "Bash(./gradlew:*)", "Bash(gradle:*)",',
      '"Bash(command -v:*)", "Bash(docker info:*)", "Bash(podman:*)",',
      '"Bash(nerdctl:*)", "Bash(finch:*)", "Bash(colima:*)", "Bash(limactl:*)",',
      '"Bash(systemctl --user start podman.socket)", "Bash(open -a Docker)",',
      '"WebFetch(domain:docs.spring.io)", "WebFetch(domain:spring.io)",',
      '"WebFetch(domain:owasp.org)", "WebFetch(domain:jakarta.ee)"',
    ],
  },
  "platform-team": {
    reload: "its platform-* agents, and /platform-feature and /platform-audit",
    permissions: [
      '"Bash(command -v:*)", "Bash(kubectl api-resources:*)",',
      '"Bash(kubectl config current-context)", "Bash(kubectl cluster-info:*)",',
      '"Bash(kubectl get ns:*)", "Bash(kubectl get crd:*)", "Bash(oc version:*)",',
      '"Bash(helm lint:*)", "Bash(helm template:*)", "Bash(kustomize build:*)",',
      '"Bash(terraform:*)", "Bash(conftest test:*)", "Bash(kubeconform:*)",',
      '"Bash(kube-score:*)", "Bash(istioctl:*)",',
      '"WebFetch(domain:kubernetes.io)", "WebFetch(domain:istio.io)",',
      '"WebFetch(domain:docs.redhat.com)", "WebFetch(domain:developer.hashicorp.com)",',
      '"WebFetch(domain:argo-cd.readthedocs.io)", "WebFetch(domain:fluxcd.io)"',
    ],
  },
};
const VALID_PLUGINS = Object.keys(PLUGINS);
const VALID_SCOPES = ["user", "project", "local"];

function printHelp() {
  console.log(`
software-factory remote plugin installer

Registers the '${MARKETPLACE}' marketplace from a git repo and installs the
selected Claude Code plugin (${VALID_PLUGINS.join(" | ")}).

Usage:
  npx git+${DEFAULT_REPO} [options]

Options:
  --plugin <name>               Plugin to install: ${VALID_PLUGINS.join(" | ")}
                                (default: ${DEFAULT_PLUGIN})
  --scope <user|project|local>  Install scope (default: user; prompted unless --yes)
  --ref <branch|tag>            Git ref of the marketplace repo (default: repo default branch)
  --repo <git-url>              Override the marketplace repo git URL
  -y, --yes                     Accept the default/passed scope without prompting
  -h, --help                    Show this help

Environment:
  SPRING_BOOT_KIT_REPO          Same as --repo
`);
}

function parseArgs(argv) {
  const opts = {
    repo: DEFAULT_REPO,
    ref: null,
    scope: "user",
    yes: false,
    plugin: DEFAULT_PLUGIN,
  };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === "-y" || a === "--yes") opts.yes = true;
    else if (a === "-h" || a === "--help") {
      printHelp();
      process.exit(0);
    } else if (a === "--plugin") opts.plugin = argv[++i];
    else if (a.startsWith("--plugin=")) opts.plugin = a.slice("--plugin=".length);
    else if (a === "--repo") opts.repo = argv[++i];
    else if (a.startsWith("--repo=")) opts.repo = a.slice("--repo=".length);
    else if (a === "--ref" || a === "--branch") opts.ref = argv[++i];
    else if (a.startsWith("--ref=")) opts.ref = a.slice("--ref=".length);
    else if (a === "--scope") opts.scope = argv[++i];
    else if (a.startsWith("--scope=")) opts.scope = a.slice("--scope=".length);
    else {
      console.error(`Unknown argument: ${a}`);
      printHelp();
      process.exit(2);
    }
  }
  if (!VALID_PLUGINS.includes(opts.plugin)) {
    console.error(
      `Invalid --plugin '${opts.plugin}'. Choose one of: ${VALID_PLUGINS.join(", ")}.`
    );
    process.exit(2);
  }
  return opts;
}

function run(cmd, args) {
  console.log(`\n$ ${cmd} ${args.join(" ")}`);
  return spawnSync(cmd, args, { stdio: "inherit" });
}

function runCapture(cmd, args) {
  console.log(`\n$ ${cmd} ${args.join(" ")}`);
  const r = spawnSync(cmd, args, { encoding: "utf8" });
  const out = `${r.stdout || ""}${r.stderr || ""}`;
  if (out.trim()) process.stdout.write(out.endsWith("\n") ? out : out + "\n");
  return { status: r.status, error: r.error, out };
}

function claudeAvailable() {
  const r = spawnSync("claude", ["--version"], { stdio: "ignore" });
  return !r.error && r.status === 0;
}

function ask(question) {
  return new Promise((resolve) => {
    const rl = readline.createInterface({
      input: process.stdin,
      output: process.stdout,
    });
    rl.question(question, (answer) => {
      rl.close();
      resolve(answer.trim());
    });
  });
}

async function resolveScope(opts) {
  // A non-TTY (CI, piped) run can't prompt: honor the passed/default scope.
  if (opts.yes || !process.stdin.isTTY) {
    if (!VALID_SCOPES.includes(opts.scope)) {
      console.error(
        `Invalid --scope '${opts.scope}'. Choose one of: ${VALID_SCOPES.join(", ")}.`
      );
      process.exit(2);
    }
    return opts.scope;
  }
  for (;;) {
    const answer = await ask(
      `\nInstall '${opts.plugin}@${MARKETPLACE}' at scope '${opts.scope}'.\n` +
        `  Enter = accept, or type user | project | local to change, or n to cancel: `
    );
    if (answer === "") return opts.scope;
    const lowered = answer.toLowerCase();
    if (lowered === "n" || lowered === "no") {
      console.log("Cancelled. Nothing was installed.");
      process.exit(0);
    }
    if (VALID_SCOPES.includes(lowered)) return lowered;
    console.log(`  '${answer}' is not a valid scope.`);
  }
}

async function main() {
  const opts = parseArgs(process.argv.slice(2));
  const pluginRef = `${opts.plugin}@${MARKETPLACE}`;
  const pluginInfo = PLUGINS[opts.plugin];

  console.log("==> software-factory remote plugin install");
  console.log(`    marketplace: ${MARKETPLACE}`);
  console.log(`    plugin:      ${pluginRef}`);
  console.log(`    source repo: ${opts.repo}${opts.ref ? ` (ref: ${opts.ref})` : ""}`);

  if (!claudeAvailable()) {
    console.error(
      "\n!! 'claude' CLI not found on PATH. Install Claude Code first:\n" +
        "   https://code.claude.com/docs/en/quickstart\n"
    );
    process.exit(1);
  }

  // Resolve scope before mutating marketplace state so bad input has no side effects.
  const scope = await resolveScope(opts);

  const source = opts.ref ? `${opts.repo}#${opts.ref}` : opts.repo;
  const added = runCapture("claude", ["plugin", "marketplace", "add", source]);
  if (added.status !== 0) {
    // Only a genuine "already registered" case is safe to recover by refreshing;
    // any other failure (repo unreachable, no marketplace.json at repo root) must
    // surface rather than be masked by updating a same-named local marketplace.
    if (/already\s+(exist|registered|added)/i.test(added.out)) {
      console.log(
        `\n   '${MARKETPLACE}' is already registered; refreshing its catalog.`
      );
      run("claude", ["plugin", "marketplace", "update", MARKETPLACE]);
    } else {
      console.error(
        `\n!! Could not add the marketplace from:\n   ${source}\n` +
          `   Confirm the repo is reachable and has .claude-plugin/marketplace.json at its root` +
          ` on the target ref.\n`
      );
      process.exit(added.status || 1);
    }
  }

  const installed = run("claude", [
    "plugin",
    "install",
    pluginRef,
    "--scope",
    scope,
  ]);
  if (installed.status !== 0) {
    console.error(
      `\n!! Install of ${pluginRef} failed (exit ${installed.status}).` +
        `\n   Verify the marketplace loaded: claude plugin marketplace list` +
        `\n   Then retry: claude plugin install ${pluginRef} --scope ${scope}`
    );
    process.exit(installed.status || 1);
  }

  const permissions = pluginInfo.permissions
    .map((line) => `        ${line}`)
    .join("\n");

  console.log(`
==> Installed ${pluginRef} (scope: ${scope}).

Next:
  - Restart Claude Code, or run /reload-plugins in an open session, so the plugin,
    ${pluginInfo.reload} load.
  - The pipeline runs build/validation tooling and fetches authoritative docs. Add
    these permissions to the target project's .claude/settings.local.json (or approve
    them when prompted):

  {
    "permissions": {
      "allow": [
${permissions}
      ]
    }
  }

Uninstall:  claude plugin uninstall ${pluginRef}
`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
