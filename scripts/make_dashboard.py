"""Build results/summary.json, the README table and docs/index.html from the regression tables.

Usage: python scripts/make_dashboard.py <regress.txt> [<regress.txt> ...]
Each file is the saved output of one repository's run_all.sh, named <repo>.txt
(for example results/uvm-fundamentals.txt). Only lines of the result table are read.
"""
import html
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
USER = "NguyenDinhNhatNguyen"
REPOS = {  # order and one-line focus, the same as the README table
    "uvm-apb-peripherals": "APB peripherals with configuration registers and interrupts",
    "uvm-bus-bridges": "Bus protocols: AHB-Lite, APB, Wishbone, AXI4-Lite",
    "uvm-serial-comm": "Serial peripherals: UART, SPI, I2C",
    "uvm-cdc-async": "Clock domain crossing",
    "uvm-fundamentals": "Datapath, memory and control blocks",
    "uvm-vip": "Reusable APB (master, slave, uvm_reg adapter), UART, SPI and I2C agents, active and passive",
}
ROW = re.compile(r"^(\S+)\s+(\S+)\s+(normal|BUG=\d+)\s+(\S+)\s+(PASS|FAIL|CAUGHT|NOT CAUGHT)\b")
# uvm-vip/sim/run_regress.sh prints: test seed bug result, one IP per test (vip_apb_test -> apb agent)
VIP_ROW = re.compile(r"^vip_(\w+)_test\s+(\S+)\s+(-|\d+)\s+(PASS|FAIL|CAUGHT|NOT CAUGHT)\b")


def parse(path):
    ips = {}
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        m = ROW.match(line)
        v = VIP_ROW.match(line)
        if m:
            ip, test, run, seed, result = m.groups()
        elif v:
            ip, seed, bug, result = v.groups()
            test, run = f"vip_{ip}_test", "normal" if bug == "-" else f"BUG={bug}"
            ip = "apb reg adapter" if ip == "reg" else f"{ip} agent"
        else:
            continue
        d = ips.setdefault(ip, {"pass": 0, "fail": 0, "caught": 0, "missed": 0, "tests": set(), "seeds": []})
        if run == "normal":
            d["pass" if result == "PASS" else "fail"] += 1
            d["tests"].add(test)
            d["seeds"].append(seed)
        else:
            d["caught" if result == "CAUGHT" else "missed"] += 1
    for d in ips.values():
        d["tests"] = sorted(d["tests"])
    return ips


def status(d):
    return "ok" if d["fail"] == 0 and d["missed"] == 0 else "bad"


def main(files):
    summary = {}
    for f in map(pathlib.Path, files):
        summary[f.stem] = parse(f)
    unknown = set(summary) - set(REPOS)
    if unknown:
        sys.exit(f"unknown repository name(s): {', '.join(sorted(unknown))}")
    (ROOT / "results").mkdir(exist_ok=True)
    (ROOT / "results" / "summary.json").write_text(json.dumps(summary, indent=1), encoding="utf-8")
    write_readme(summary)
    write_html(summary)
    n_ip = sum(len(v) for v in summary.values())
    print(f"{n_ip} IPs from {len(summary)} repositories")


def totals(summary):
    t = {"ip": 0, "pass": 0, "fail": 0, "caught": 0, "missed": 0}
    for ips in summary.values():
        for d in ips.values():
            t["ip"] += 1
            for k in ("pass", "fail", "caught", "missed"):
                t[k] += d[k]
    return t


def write_readme(summary):
    t = totals(summary)
    badge = lambda label, msg, color: f"![{label}](https://img.shields.io/badge/{label.replace(' ', '%20')}-{msg.replace(' ', '%20')}-{color})"
    color = "brightgreen" if t["fail"] == 0 and t["missed"] == 0 else "red"
    lines = [
        badge("IPs and agents", str(t["ip"]), "blue"),
        badge("normal runs", f"{t['pass']} of {t['pass'] + t['fail']} pass", color),
        badge("bug runs", f"{t['caught']} of {t['caught'] + t['missed']} caught", color),
        "",
        "| Repository | IPs | Normal runs passed | Bug runs caught | Focus |",
        "|---|---|---|---|---|",
    ]
    for repo, focus in REPOS.items():
        ips = summary.get(repo)
        if ips is None:
            continue
        p = sum(d["pass"] for d in ips.values()); f = sum(d["fail"] for d in ips.values())
        c = sum(d["caught"] for d in ips.values()); m = sum(d["missed"] for d in ips.values())
        lines.append(f"| [{repo}](https://github.com/{USER}/{repo}) | {', '.join(ips)} | {p} of {p + f} | {c} of {c + m} | {focus} |")
    block = "\n".join(lines)
    readme = ROOT / "README.md"
    s = readme.read_text(encoding="utf-8")
    start, end = "<!-- dashboard:start -->", "<!-- dashboard:end -->"
    if start not in s:
        sys.exit("README.md has no <!-- dashboard:start --> marker")
    s = s[: s.index(start) + len(start)] + "\n" + block + "\n" + s[s.index(end):]
    readme.write_text(s, encoding="utf-8")


def write_html(summary):
    t = totals(summary)
    tpl = (ROOT / "scripts" / "dashboard.tpl.html").read_text(encoding="utf-8")
    blocks = []
    for i, (repo, focus) in enumerate(REPOS.items()):
        ips = summary.get(repo)
        if ips is None:
            continue
        cells = []
        for ip, d in ips.items():
            runs = d["pass"] + d["fail"]
            bugs = d["caught"] + d["missed"]
            tip = f"{ip}: {d['pass']} of {runs} normal runs passed, {d['caught']} of {bugs} bug runs caught. Tests: {', '.join(d['tests'])}"
            cells.append(
                f'<a class="cell {status(d)}" href="https://github.com/{USER}/{repo}/tree/main/{ip.split()[0]}" '
                f'title="{html.escape(tip)}"><span class="ip">{html.escape(ip)}</span>'
                f'<span class="nums">{d["pass"]}/{runs} pass, {d["caught"]}/{bugs} caught</span></a>'
            )
        blocks.append(
            f'<section class="block l{i}" style="--n:{len(ips)}" aria-labelledby="r{i}">'
            f'<h2 id="r{i}"><a href="https://github.com/{USER}/{repo}">{repo}</a></h2>'
            f'<p class="focus">{html.escape(focus)}</p><div class="cells">{"".join(cells)}</div></section>'
        )
    out = (tpl.replace("{{BLOCKS}}", "\n".join(blocks))
              .replace("{{IPS}}", str(t["ip"]))
              .replace("{{PASS}}", f"{t['pass']} of {t['pass'] + t['fail']}")
              .replace("{{CAUGHT}}", f"{t['caught']} of {t['caught'] + t['missed']}"))
    (ROOT / "docs").mkdir(exist_ok=True)
    (ROOT / "docs" / "index.html").write_text(out, encoding="utf-8")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
