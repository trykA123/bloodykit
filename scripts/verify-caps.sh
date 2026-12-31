#!/bin/sh
set -eu

# Capability confinement, FFI hygiene, and .Git-publishability verifier for bloodykit (25/25 libs).
# 1. Structurally parses every libs/*/package.blood and libs-ui/*/package.blood:
#    - verifies exact expected manifest count (25/25) and exact top-level caps: [...]
#    - verifies every production Dep declares explicit caps: [...] within its target ceiling
#    - enforces 0 .Net, 0 .Process, 0 .Clock, 0 ffi: blocks, 0 allow_ffi: true, 0 relative ../ .Path deps
# 2. Verifies zero std.sys.Host, zero btest in production code, and zero ambient OS probes
#    (std.os.host_arch_raw / std.os.host_cpu) across all libs/ and libs-ui/ sources.
# 3. Verifies workspace.blood keeps grants: [] clean.
# 4. Runs isolated positive and negative `blood check` proofs confirming compiler rejection of
#    unauthorized .Fs, .Net, and .Process service wiring.

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH='' cd -- "$SCRIPT_DIR/.." && pwd)
TARGET_ROOT="${1:-$REPO_ROOT}"
if [ ! -d "$TARGET_ROOT" ]; then
    echo "FAIL: target_root: directory does not exist: $TARGET_ROOT" >&2
    exit 1
fi
TARGET_ROOT=$(CDPATH='' cd -- "$TARGET_ROOT" && pwd)
cd "$TARGET_ROOT"

PASS=0
FAIL=0

ok() { PASS=$((PASS + 1)); }
fail() {
    echo "FAIL: $1: $2" >&2
    FAIL=$((FAIL + 1))
}

# 1. Structural manifest, capability ceiling, FFI, and .Path-dep verification
set +e
manifest_report=$(bun - "$TARGET_ROOT" <<'EOF'
import { existsSync, readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";

const root = process.argv[2];
const manifests: string[] = [];
for (const dir of ["libs", "libs-ui"]) {
  const base = join(root, dir);
  if (!existsSync(base)) continue;
  for (const ent of readdirSync(base, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name))) {
    if (!ent.isDirectory()) continue;
    const mf = join(base, ent.name, "package.blood");
    if (existsSync(mf)) manifests.push(`${dir}/${ent.name}/package.blood`);
  }
}

function stripCommentsAndStrings(src: string): string {
  let out = "";
  let i = 0;
  while (i < src.length) {
    const c = src[i];
    if (c === "/" && src[i + 1] === "/") {
      while (i < src.length && src[i] !== "\n") i++;
      continue;
    }
    if (c === '"') {
      out += '"';
      i++;
      while (i < src.length) {
        if (src[i] === "\\" && i + 1 < src.length) { out += "  "; i += 2; continue; }
        if (src[i] === '"') { out += '"'; i++; break; }
        out += /[A-Za-z0-9._\/-]/.test(src[i]) ? src[i] : " ";
        i++;
      }
      continue;
    }
    out += c;
    i++;
  }
  return out;
}

function extractBalanced(src: string, openIdx: number, openCh: string, closeCh: string): { inner: string; end: number } | null {
  if (src[openIdx] !== openCh) return null;
  let depth = 0;
  for (let i = openIdx; i < src.length; i++) {
    if (src[i] === openCh) depth++;
    else if (src[i] === closeCh) {
      depth--;
      if (depth === 0) return { inner: src.slice(openIdx + 1, i), end: i };
    }
  }
  return null;
}

function findTopLevel(block: string, fieldName: string, kind: "list" | "string" | "block" | "bool"): string[] {
  const found: string[] = [];
  let brace = 0;
  let bracket = 0;
  let i = 0;
  const re = kind === "list"
    ? new RegExp(`^${fieldName}\\s*:\\s*\\[`)
    : kind === "string"
      ? new RegExp(`^${fieldName}\\s*:\\s*"([^"]*)"`)
      : kind === "bool"
        ? new RegExp(`^${fieldName}\\s*:\\s*(true|false)\\b`)
        : new RegExp(`^${fieldName}\\s*:\\s*[A-Za-z_][A-Za-z0-9_]*\\s*\\{`);
  while (i < block.length) {
    const c = block[i];
    if (c === "{") { brace++; i++; continue; }
    if (c === "}") { brace--; i++; continue; }
    if (c === "[") { bracket++; i++; continue; }
    if (c === "]") { bracket--; i++; continue; }
    if (brace === 0 && bracket === 0 && (i === 0 || !/[A-Za-z0-9_]/.test(block[i - 1]))) {
      const m = block.slice(i).match(re);
      if (m) {
        if (kind === "string" || kind === "bool") {
          found.push(m[1]);
          i += m[0].length;
          continue;
        }
        const openCh = kind === "list" ? "[" : "{";
        const closeCh = kind === "list" ? "]" : "}";
        const bal = extractBalanced(block, i + m[0].length - 1, openCh, closeCh);
        found.push(bal ? bal.inner : "\u0000unbalanced");
        if (bal) { i = bal.end + 1; continue; }
      }
    }
    i++;
  }
  return found;
}

function capSet(inner: string): Set<string> {
  return new Set((inner.match(/\.[A-Za-z]+/g) ?? []).map((s) => s.slice(1)));
}

function blocksOf(inner: string, head: string): string[] {
  const out: string[] = [];
  const re = new RegExp(`\\b${head}\\s*\\{`, "g");
  let m: RegExpExecArray | null;
  while ((m = re.exec(inner)) !== null) {
    const bal = extractBalanced(inner, m.index + m[0].length - 1, "{", "}");
    if (!bal) { out.push("\u0000unbalanced"); break; }
    out.push(bal.inner);
    re.lastIndex = bal.end + 1;
  }
  return out;
}

const EXACT_CAPS: Record<string, string[]> = {
  bcore: [],
  bjson: [],
  bcrypto: [],
  bstats: [],
  bsched: [],
  blex: [],
  bmotion: [],
  bhtml: [],
  burl: [],
  bnet: [],
  badblock: [],
  bproxy: [],
  bhttp_mw: [],
  bpinyin: [],
  bthumbhash: [],
  bmodel: [],
  bbpe: [],
  btest: [],
  bui_tokens: [],
  bui_motion: [],
  bui_fx: [],
  bseed: ["Random"],
  bwalk: ["Fs"],
  bio: ["Fs", "Stdio"],
  basync: ["Fs", "Scheduler"],
};

const errors: string[] = [];
let checks = 0;
if (manifests.length !== Object.keys(EXACT_CAPS).length) {
  errors.push(`manifest_count: expected ${Object.keys(EXACT_CAPS).length} manifests, found ${manifests.length}`);
}

const pkgs: Array<{ rel: string; name: string; inner: string; caps: Set<string> }> = [];
for (const rel of manifests) {
  const raw = readFileSync(join(root, rel), "utf8");
  const cleaned = stripCommentsAndStrings(raw);
  const blocks = blocksOf(cleaned, "Package");
  if (blocks.length !== 1 || blocks[0].startsWith("\u0000")) {
    errors.push(`manifest_syntax: ${rel} must contain exactly one balanced top-level Package { ... } block`);
    continue;
  }
  const inner = blocks[0];
  const pkgName = findTopLevel(inner, "name", "string")[0] ?? "";
  const caps = findTopLevel(inner, "caps", "list");
  const testCaps = findTopLevel(inner, "test_caps", "list");
  if (caps.length !== 1) {
    errors.push(`manifest_caps: ${rel} must declare exactly one package-level caps: [...]`);
    continue;
  }
  if (testCaps.length > 1) {
    errors.push(`manifest_test_caps_duplicate: ${rel} declares test_caps: [...] ${testCaps.length} times`);
  }
  const pkgCapSet = capSet(caps[0]);
  if (pkgCapSet.has("Net")) errors.push(`manifest_banned_net: ${rel} declares banned capability .Net`);
  if (pkgCapSet.has("Process")) errors.push(`manifest_banned_process: ${rel} declares banned capability .Process`);
  if (pkgCapSet.has("Clock")) errors.push(`manifest_banned_clock: ${rel} declares banned capability .Clock`);
  if (!(pkgName in EXACT_CAPS)) {
    errors.push(`manifest_unknown_pkg: ${rel} declares unexpected package '${pkgName}'`);
  } else {
    const want = new Set(EXACT_CAPS[pkgName]);
    const extra = [...pkgCapSet].filter((c) => !want.has(c));
    const missing = [...want].filter((c) => !pkgCapSet.has(c));
    if (extra.length > 0 || missing.length > 0) {
      errors.push(`manifest_exact_caps: ${rel} (${pkgName}) caps mismatch (extra=[${extra.join(",")}], missing=[${missing.join(",")}])`);
    }
  }
  const ffiBlocks = findTopLevel(inner, "ffi", "block");
  if (ffiBlocks.length > 0) {
    errors.push(`manifest_ffi_disallowed: ${rel} declares ffi: block (forbidden in bloodykit)`);
  }
  if (/\.Path\s*\{/.test(cleaned)) {
    errors.push(`manifest_path_dep: ${rel} uses .Path dep (must use bare sibling Dep names for .Git lockability)`);
  }
  checks += 4;
  pkgs.push({ rel, name: pkgName, inner, caps: pkgCapSet });
}

const wsCaps = new Map(pkgs.map((p) => [p.name, p.caps]));

for (const p of pkgs) {
  for (const field of ["deps", "test_deps"] as const) {
    const lists = findTopLevel(p.inner, field, "list");
    if (lists.length > 1) errors.push(`manifest_${field}_duplicate: ${p.rel} declares ${field}: [...] more than once`);
    let depNo = 0;
    for (const d of blocksOf(lists[0] ?? "", "Dep")) {
      depNo++;
      if (d.startsWith("\u0000")) { errors.push(`dep_syntax: ${p.rel} ${field} Dep #${depNo} unbalanced`); break; }
      const dn = findTopLevel(d, "name", "string")[0] ?? `#${depNo}`;
      const dc = findTopLevel(d, "caps", "list");
      if (dc.length !== 1) { errors.push(`dep_caps: ${p.rel} ${field} Dep ${dn} must declare explicit caps: [...]`); continue; }
      const dCapSet = capSet(dc[0]);
      if (dCapSet.has("Net") || dCapSet.has("Process") || dCapSet.has("Clock")) {
        errors.push(`dep_banned_cap: ${p.rel} ${field} Dep ${dn} declares banned cap`);
        continue;
      }
      const allowFfi = findTopLevel(d, "allow_ffi", "bool");
      if (allowFfi.includes("true")) {
        errors.push(`dep_allow_ffi: ${p.rel} ${field} Dep ${dn} sets allow_ffi: true (forbidden in bloodykit)`);
        continue;
      }
      if (field === "deps" && dn === "btest") {
        errors.push(`dep_btest_prod: ${p.rel} declares btest in production deps`);
        continue;
      }
      const ceiling = wsCaps.get(dn);
      if (!ceiling) { errors.push(`dep_ceiling_unknown: ${p.rel} ${field} Dep ${dn} not found in workspace`); continue; }
      const extra = [...dCapSet].filter((c) => !ceiling.has(c));
      if (extra.length > 0) { errors.push(`dep_caps_ceiling: ${p.rel} ${field} Dep ${dn} grants [.${extra.join(", .")}] beyond ceiling`); continue; }
      checks++;
    }
  }
}

if (errors.length > 0) {
  for (const e of errors) console.error(`FAIL: ${e}`);
  process.exit(1);
}
console.log(`${manifests.length} ${checks}`);
EOF
)
manifest_rc=$?
set -e
if [ "$manifest_rc" -ne 0 ]; then
    FAIL=$((FAIL + 1))
    manifest_count=0
else
    manifest_count=$(printf '%s' "$manifest_report" | awk '{print $1}')
    manifest_checks=$(printf '%s' "$manifest_report" | awk '{print $2}')
    PASS=$((PASS + manifest_checks))
fi

# 2. Zero production std.sys.Host, zero production btest, zero ambient OS probes across libs/ and libs-ui/
host_hits=$(find libs libs-ui -type f -name '*.blood' ! -name '*_tests.blood' ! -path 'libs/btest/*' -exec grep -Hn 'std\.sys\.Host' {} + 2>/dev/null || true)
if [ -n "$host_hits" ]; then
    fail "no_host_bundle" "found std.sys.Host in production code:\n$host_hits"
else
    ok
fi

btest_prod_hits=$(find libs libs-ui -type f -name '*.blood' ! -name '*_tests.blood' ! -path 'libs/btest/*' -exec grep -Hn '\bbtest\.' {} + 2>/dev/null || true)
if [ -n "$btest_prod_hits" ]; then
    fail "btest_prod_only" "found btest reference in production source:\n$btest_prod_hits"
else
    ok
fi

probe_hits=$(bun - "$TARGET_ROOT" <<'EOF'
import { readdirSync, readFileSync } from "node:fs";
import { join } from "node:path";

const root = process.argv[2];
const hits: string[] = [];
function walk(dir: string, relBase: string): void {
  for (const ent of readdirSync(dir, { withFileTypes: true })) {
    const abs = join(dir, ent.name);
    const rel = relBase ? `${relBase}/${ent.name}` : ent.name;
    if (ent.isDirectory()) { walk(abs, rel); continue; }
    if (!ent.name.endsWith(".blood") || ent.name.endsWith("_tests.blood")) continue;
    const lines = readFileSync(abs, "utf8").split("\n");
    for (let i = 0; i < lines.length; i++) {
      const code = lines[i].replace(/\/\/.*$/, "");
      if (/\bstd\.os\.(host_arch_raw|host_cpu)\s*\(/.test(code)) {
        hits.push(`${rel}:${i + 1}:${lines[i].trim()}`);
      }
    }
  }
}
walk(join(root, "libs"), "libs");
walk(join(root, "libs-ui"), "libs-ui");
if (hits.length > 0) console.log(hits.join("\n"));
EOF
)
if [ -n "$probe_hits" ]; then
    fail "no_ambient_os_probes" "found ambient OS probe in library code:\n$probe_hits"
else
    ok
fi

# 3. Verify workspace.blood keeps grants: [] clean and lists both libs/* and libs-ui/*
if [ -f workspace.blood ] && grep -Eq '^[[:space:]]*grants:[[:space:]]*\[\]' workspace.blood; then
    ok
else
    fail "workspace_grants" "workspace.blood missing or does not keep grants: []"
fi

if [ -f workspace.blood ] && grep -Fq '"libs/*"' workspace.blood && grep -Fq '"libs-ui/*"' workspace.blood; then
    ok
else
    fail "workspace_members" "workspace.blood must declare both libs/* and libs-ui/*"
fi

# 4. Isolated compiler capability proofs (positive narrow + negative .Fs, .Net, .Process)
TMP_ROOT=$(mktemp -d)
TMP_DB=$(mktemp -d)
trap 'rm -rf "$TMP_ROOT" "$TMP_DB"' EXIT INT TERM

run_cap_proof() {
    name="$1"
    caps_list="$2"
    provide_body="$3"
    expect_deny_cap="$4"
    pdir="$TMP_ROOT/$name"
    mkdir -p "$pdir/.git" "$pdir/pkg"
    printf 'Workspace {\n    toolchain: "0.0.28"\n    members: ["pkg"]\n    grants: []\n}\n' > "$pdir/workspace.blood"
    printf 'Package {\n    name: "%s"\n    src: "."\n    entry: "%s.main"\n    caps: %s\n}\n' "$name" "$name" "$caps_list" > "$pdir/pkg/package.blood"
    printf 'namespace %s\npub fn main() -> u8 {\n    %s\n}\n' "$name" "$provide_body" > "$pdir/pkg/main.blood"
    set +e
    out=$(cd "$pdir" && BLOOD_DB="$TMP_DB/db-$name" blood check 2>&1)
    rc=$?
    set -e
    if [ -z "$expect_deny_cap" ]; then
        if [ "$rc" -eq 0 ]; then ok
        else fail "$name" "authorized narrow layers failed blood check (rc=$rc):\n$out"; fi
    else
        if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q 'rejected service_wiring' && printf '%s' "$out" | grep -q "does not declare capability \`\\.${expect_deny_cap}\`"; then
            ok
        else
            fail "$name" "unauthorized .${expect_deny_cap} did not fail with expected service_wiring error (rc=$rc):\n$out"
        fi
    fi
}

run_cap_proof pos_narrow "[.Env, .Fs, .Stdio]" 'provide { std.sys.SystemEnv, std.sys.SystemFs, std.sys.SystemStdio } { let _ = std.os.args(); 0u8 }' ""
run_cap_proof neg_pure_fs "[]" 'provide { std.sys.SystemFs } { let _ = std.sys.Fs.exists(".") catch { _ => false }; 0u8 }' "Fs"
run_cap_proof neg_cli_net "[.Env, .Fs, .Stdio]" 'provide { std.sys.SystemEnv, std.sys.SystemFs, std.sys.SystemStdio, std.sys.Net.Live } { 0u8 }' "Net"
run_cap_proof neg_cli_process "[.Env, .Fs, .Stdio]" 'provide { std.sys.SystemEnv, std.sys.SystemFs, std.sys.SystemStdio, std.sys.SystemProcess } { 0u8 }' "Process"

if [ "$FAIL" -eq 0 ]; then
    echo "verify-caps summary: manifests=$manifest_count PASS=$PASS FAIL=0"
    exit 0
else
    echo "verify-caps summary: FAIL ($FAIL failure(s) across $manifest_count manifests)" >&2
    exit 1
fi
