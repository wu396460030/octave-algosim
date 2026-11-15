#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""pf_check.py — 结果裁判/数据体检原型（纯标准库，零第三方依赖）

角色：不重算算法，只判对错。两个模式：
  1) 结果复核：解析用户跑出来的 stdout，对照 expected/ 基准出偏差表
  2) 数据体检：贴数据前先查形/缺失/量纲/结构性异常

设计要点：
  - 优先读契约第 9 条的 `[KV] key=value` 段（确定性解析）
  - 兼容旧格式（中文标签 `标签 = 数值`），但会明确报告"歧义行"，不装作能解析
  - 退出码：0=全 PASS，1=有 FAIL，2=用法/解析错误

用法：
  python pf_check.py my_out.txt --demo demo_pid_tuning
  python pf_check.py --data my_data.csv --demo demo_graph_shortest_flow
  python pf_check.py --self-test
"""

import argparse
import csv
import io
import json
import math
import os
import re
import sys

if hasattr(sys.stdout, "reconfigure"):
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass

NUM_RE = re.compile(r"[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?")
KV_RE = re.compile(r"^\s*\[KV\]\s*([^\s=]+)\s*=\s*(.+?)\s*$")
LEGACY_RE = re.compile(r"^\s*([^=]{1,40}?)\s*=\s*(.+?)\s*$")

OK, FAIL, WARN, INFO = "[CHK] PASS", "[CHK] FAIL", "[WARN]", "[INFO]"


# ---------------------------------------------------------------- 数值工具
def to_float(s):
    try:
        v = float(s)
        return v if math.isfinite(v) else None
    except (TypeError, ValueError):
        return None


def nums_in(text):
    """抽出文本中所有数值（保留原始串顺序）。"""
    out = []
    for m in NUM_RE.finditer(text):
        v = to_float(m.group(0))
        if v is not None:
            out.append(v)
    return out


def rel_dev(a, b):
    """相对偏差；两边都接近 0 时退回绝对偏差。"""
    d = abs(a - b)
    scale = max(abs(a), abs(b))
    if scale < 1e-12:
        return d
    return d / scale


def fmt(v):
    if v is None:
        return "None"
    if isinstance(v, list):
        return "[" + " ".join(fmt(x) for x in v) + "]"
    if v == 0:
        return "0"
    if abs(v) >= 1e4 or abs(v) < 1e-3:
        return "%.4e" % v
    return "%g" % v


def fmtd(dev):
    return "%.2e" % dev


# ---------------------------------------------------------------- 解析
def extract_kv(text):
    """契约格式：[KV] key=value，value 可含多个数字。返回 (dict, 行数)。"""
    kv, n = {}, 0
    for line in text.splitlines():
        m = KV_RE.match(line)
        if not m:
            continue
        key, raw = m.group(1), m.group(2)
        vals = nums_in(raw)
        if not vals:
            continue
        kv[key] = vals if len(vals) > 1 else vals[0]
        n += 1
    return kv, n


def extract_legacy(text):
    """旧格式：中文标签 = 数值。右值多数字时报歧义（取第一个并计数）。"""
    kv, ambiguous, skipped = {}, [], 0
    for line in text.splitlines():
        if line.lstrip().startswith("[KV]"):
            continue
        if "----" in line or "====" in line:
            skipped += 1          # 分隔线/小节标题，不是指标
            continue
        m = LEGACY_RE.match(line)
        if not m:
            continue
        label, rhs = m.group(1).strip(), m.group(2).strip()
        if not label:
            skipped += 1
            continue
        vals = nums_in(rhs)
        if not vals:
            skipped += 1
            continue
        if " " in label and len(vals) > 3:
            skipped += 1          # 表格行（多列数据），不是单个指标
            continue
        if len(label) > 30:
            skipped += 1          # 长叙述行，误判概率高
            continue
        if len(vals) > 1:
            ambiguous.append((label, rhs))
        kv[label] = vals if len(vals) > 1 else vals[0]
    return kv, ambiguous, skipped


def flatten(v):
    return v if isinstance(v, list) else [v]


# ---------------------------------------------------------------- 比对
def compare(cand, ref, tol):
    rows, npass, nfail = [], 0, 0
    for key in ref:
        rv = flatten(ref[key])
        if key not in cand:
            rows.append((FAIL, key, "MISSING", fmt(rv[0]), "-"))
            nfail += 1
            continue
        cv = flatten(cand[key])
        # 逐元素比；长度不等也判 FAIL
        if len(cv) != len(rv):
            rows.append((FAIL, key, "len %d vs %d" % (len(cv), len(rv)), fmt(rv[0]), "-"))
            nfail += 1
            continue
        worst, worst_i = 0.0, 0
        for i, (a, b) in enumerate(zip(cv, rv)):
            d = rel_dev(a, b)
            if d > worst:
                worst, worst_i = d, i
        def show(vals, i):
            return fmt(vals) if len(vals) > 1 else fmt(vals[i])
        if worst <= tol:
            rows.append((OK, key, show(cv, worst_i), show(rv, worst_i), fmtd(worst)))
            npass += 1
        else:
            rows.append((FAIL, key, show(cv, worst_i), show(rv, worst_i), fmtd(worst)))
            nfail += 1
    extra = [k for k in cand if k not in ref]
    return rows, npass, nfail, extra


# ---------------------------------------------------------------- 定位基准
def find_ref(demo, roots):
    names = ["%s.out.txt" % demo, "%s.out" % demo, "%s.txt" % demo]
    for root in roots:
        if not os.path.isdir(root):
            continue
        for n in names:
            p = os.path.join(root, n)
            if os.path.isfile(p):
                return p
    return None


# ---------------------------------------------------------------- 数据体检
def load_table(path):
    """读 CSV / 空白分隔的数字矩阵。返回 (rows, 说明)。空单元格记为 nan。"""
    with open(path, "r", encoding="utf-8-sig", errors="replace") as f:
        raw = f.read()
    rows = []

    def cell_to_num(cell):
        c = cell.strip()
        if c == "":
            return float("nan")
        low = c.lower()
        if low == "inf":
            return float("inf")
        if low == "-inf":
            return float("-inf")
        v = to_float(c)
        return v if v is not None else float("nan")

    header = None
    if path.lower().endswith(".csv"):
        recs = [r for r in csv.reader(io.StringIO(raw)) if any(x.strip() for x in r)]
        # 表头识别：首行里能解析成数字的单元格不到一半，且后面还有行
        if len(recs) > 1:
            n_num = sum(1 for c in recs[0] if to_float(c.strip()) is not None)
            if n_num * 2 < len(recs[0]):
                header = [c.strip() for c in recs[0]]
                recs = recs[1:]
        for rec in recs:
            rows.append([cell_to_num(x) for x in rec])
        how = "CSV（按逗号切列）"
    else:
        for line in raw.splitlines():
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            vals = [float(x) for x in nums_in(line)]
            rows.append(vals if vals else [float("nan")])
        how = "空白分隔数值（按正则抽数）"
    return rows, how, header


def data_check(path, demo):
    rows, how, header = load_table(path)
    print("[DATA] file   : %s" % path)
    print("[DATA] 解析方式: %s" % how)
    if header:
        print("%s 已识别表头并跳过第 1 行: %s" % (OK, ", ".join(header)))
    if not rows:
        print("%s 空文件或没有可用数值" % FAIL)
        return 1

    fails = [0]

    def bad(msg):
        fails[0] += 1
        print("%s %s" % (FAIL, msg))

    def good(msg):
        print("%s %s" % (OK, msg))

    def warn(msg):
        print("%s %s" % (WARN, msg))

    nrow = len(rows)
    lens = sorted({len(r) for r in rows})
    ncol = lens[-1] if lens else 0
    flat = [v for r in rows for v in r]
    finite_all = [v for v in flat if isinstance(v, float) and math.isfinite(v)]
    n_nan = sum(1 for v in flat if isinstance(v, float) and math.isnan(v))
    n_inf = sum(1 for v in flat if isinstance(v, float) and math.isinf(v))

    print("[DATA] 形状   : %d 行 x %d 列" % (nrow, ncol))
    if len(lens) > 1:
        bad("列数不齐（出现 %s 种列数）—— 多半是分隔符、空单元格或空行问题" % lens)
    else:
        good("列数一致")
    print("%s NaN %d 个 / Inf %d 个" % (OK if n_nan == 0 else FAIL, n_nan, n_inf))
    if n_nan:
        fails[0] += 1
        where = [(i + 1, j + 1) for i, r in enumerate(rows) for j, v in enumerate(r)
                 if isinstance(v, float) and math.isnan(v)]
        print("       前 5 处空值/非数: %s" % where[:5])

    # 常数列（对优化/拟合是典型的"无信息列"），仅在对齐时检查
    if len(lens) == 1 and ncol > 1:
        const_cols = []
        for j in range(ncol):
            col = [r[j] for r in rows if isinstance(r[j], float) and math.isfinite(r[j])]
            if col and max(col) - min(col) < 1e-12:
                const_cols.append(j + 1)
        if const_cols:
            warn("常数列: %s（这些列不含信息，确认是否漏填）" % const_cols)

    # 图论类专项
    if demo and "graph" in demo:
        print("[DATA] 图论专项检查")
        square = (len(lens) == 1 and nrow == ncol)
        if not square:
            bad("邻接矩阵应为方阵，实际 %dx%d（列数不齐或行列不等）" % (nrow, ncol))
        else:
            good("方阵 %dx%d" % (nrow, ncol))

        m = min(nrow, ncol)

        def at(i, j):
            r = rows[i]
            return r[j] if j < len(r) else float("nan")

        if square:
            diag = [at(i, i) for i in range(m)]
            nz = [i + 1 for i, v in enumerate(diag)
                  if math.isfinite(v) and abs(v) > 1e-12]
            if nz:
                warn("对角非零: 节点 %s（最短路要求对角为 0 或 Inf，否则算法会走自环）" % nz[:5])
            else:
                good("对角为 0/Inf")

            asym = 0
            for i in range(m):
                for j in range(m):
                    a, b = at(i, j), at(j, i)
                    if math.isinf(a) and math.isinf(b) and a == b:
                        continue
                    if a != a or b != b:          # 任一为 nan
                        continue
                    if rel_dev(a, b) > 1e-9:
                        asym += 1
            if asym:
                warn("矩阵不对称（%d 处）—— 有向图请确认；按无向图处理会把单行道当双向" % asym)
            else:
                good("对称（按无向图处理）")

        neg = [(i + 1, j + 1) for i in range(nrow) for j in range(len(rows[i]))
               if isinstance(rows[i][j], float) and math.isfinite(rows[i][j]) and rows[i][j] < 0]
        if neg:
            bad("存在负权边 %s —— Dijkstra 不支持负权，请改用 Bellman-Ford" % neg[:5])
        else:
            good("无负权边")

    if finite_all:
        mn, mx = min(finite_all), max(finite_all)
        print("[DATA] 取值   : [%s, %s]" % (fmt(mn), fmt(mx)))
        if mn == mx and len(finite_all) > 1:
            bad("全部数值相同，数据无变化")
        elif mx > 0 and mn < 0 and abs(mn) > 1e6 * max(abs(mx), 1e-12):
            warn("量级跨度 >1e6，建议先做归一化")

    print("[DATA] 体检结论: %s" % ("通过（%d 项需确认）" % 0 if fails[0] == 0 else "%d 处不合格" % fails[0]))
    return 0 if fails[0] == 0 else 1


# ---------------------------------------------------------------- 可解析性审计
def audit(dirpath):
    """扫描目录下所有 *.out.txt，判定能否被稳定解析。这是迁 [KV] 的差距清单。"""
    if not os.path.isdir(dirpath):
        print("%s 目录不存在: %s" % (FAIL, dirpath))
        return 2
    files = sorted(f for f in os.listdir(dirpath) if f.endswith(".out.txt"))
    if not files:
        print("%s 目录下没有 *.out.txt" % FAIL)
        return 2
    print("%-34s %-6s %-6s %-8s %s" % ("基准文件", "[KV]", "legacy", "歧义", "判定"))
    print("-" * 78)
    n_ok = 0
    for fn in files:
        text = open(os.path.join(dirpath, fn), encoding="utf-8", errors="replace").read()
        _kv, n_kv = extract_kv(text)
        lg, amb, _sk = extract_legacy(text)
        n_lg = len(lg)
        if n_kv >= 2:
            verdict, n_ok = "OK 契约格式", n_ok + 1
        elif n_lg >= 2:
            verdict = "可用但不稳（建议迁 [KV]）"
            n_ok += 1
        elif n_lg == 1:
            verdict = "仅 1 项，等于不可用"
        else:
            verdict = "不可解析 —— 必须改造输出"
        print("%-34s %-6d %-6d %-8d %s" % (fn, n_kv, n_lg, len(amb), verdict))
    print("-" * 78)
    print("[AUDIT] %d/%d 可用；不合格的需要在 demo 末尾补 `[KV] key=value` 段" % (n_ok, len(files)))
    return 0 if n_ok == len(files) else 1


# ---------------------------------------------------------------- 自检
def self_test():
    """不依赖外部文件，验证解析/比对/扰动检测三条链路。"""
    print("=== pf_check self-test ===")
    fails = 0

    def chk(cond, msg):
        nonlocal fails
        print(("  %s %s" % (OK, msg)) if cond else ("  %s %s" % (FAIL, msg)))
        if not cond:
            fails += 1

    # 1) [KV] 解析
    kv, n = extract_kv("[KV] kp=0.25\n[KV] path=1 2 3\n噪声行\n")
    chk(n == 2 and kv["kp"] == 0.25, "[KV] 段解析（含向量值）")
    chk(kv.get("path") == [1.0, 2.0, 3.0], "[KV] 向量值解析")

    # 2) legacy 解析 + 歧义上报
    legacy, amb, _ = extract_legacy("最短距离 = 15\ng 值收敛     = 最大 1.0247 (理论最优 1)\n")
    chk(legacy.get("最短距离") == 15.0, "legacy 中文标签解析")
    chk(len(amb) == 1, "legacy 歧义行被标记（不装作能解析）")

    # 3) 比对逻辑
    rows, np_, nf, _ = compare({"a": 1.0, "b": [1.0, 2.0]},
                               {"a": 1.0 + 1e-9, "b": [1.0, 2.0]}, 1e-6)
    chk(np_ == 2 and nf == 0, "容差内判 PASS")
    rows, np_, nf, _ = compare({"a": 1.01}, {"a": 1.0}, 1e-6)
    chk(nf == 1, "超容差判 FAIL")
    rows, np_, nf, _ = compare({}, {"a": 1.0}, 1e-6)
    chk(nf == 1 and rows[0][2] == "MISSING", "缺项判 MISSING")

    print("=== self-test %s ===" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
    return 0 if fails == 0 else 1


# ---------------------------------------------------------------- 主流程
def main(argv=None):
    ap = argparse.ArgumentParser(add_help=True, description="结果裁判 / 数据体检（纯标准库）")
    ap.add_argument("candidate", nargs="?", help="用户跑出来的 stdout 文件")
    ap.add_argument("--demo", default=None, help="demo 名（用于定位 expected/<demo>.out.txt）")
    ap.add_argument("--ref", default=None, help="直接指定基准文件，优先于 --demo 定位")
    ap.add_argument("--root", action="append", default=[], help="基准搜索目录，可多次给")
    ap.add_argument("--data", default=None, help="数据体检模式：CSV 或数值矩阵文件")
    ap.add_argument("--tol", type=float, default=1e-6, help="相对容差，默认 1e-6")
    ap.add_argument("--json", action="store_true", help="机器可读输出")
    ap.add_argument("--self-test", action="store_true", help="跑内置自检")
    ap.add_argument("--audit", default=None, metavar="DIR",
                    help="可解析性审计：扫描目录下所有 *.out.txt，报告能否被稳定解析")
    a = ap.parse_args(argv)

    if a.self_test:
        return self_test()
    if a.audit:
        return audit(a.audit)
    if a.data:
        return data_check(a.data, a.demo)

    if not a.candidate:
        ap.print_help()
        return 2

    # 定位基准
    ref_path = a.ref
    if not ref_path and a.demo:
        roots = a.root or [
            os.path.join(os.getcwd(), "expected"),
            os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "expected"),
            os.path.join(os.path.dirname(os.path.abspath(__file__)), "..",
                         "skills", "_staging_lite", "octave-algosim-lite", "expected"),
        ]
        ref_path = find_ref(a.demo, roots)
    if not ref_path or not os.path.isfile(ref_path):
        print("%s 找不到基准文件（--demo %s）。请用 --ref 直接指定。" % (FAIL, a.demo))
        return 2

    with open(a.candidate, "r", encoding="utf-8", errors="replace") as f:
        cand_text = f.read()
    with open(ref_path, "r", encoding="utf-8", errors="replace") as f:
        ref_text = f.read()

    # 解析：优先 [KV]
    cand_kv, cand_n = extract_kv(cand_text)
    ref_kv, ref_n = extract_kv(ref_text)
    ambiguous = []
    if ref_n and cand_n:
        mode = "[KV] key=value（契约格式）"
        cand, ref = cand_kv, ref_kv
    else:
        mode = "legacy '标签 = 数值'（旧格式，建议迁到 [KV]）"
        cand, _amb1, _s1 = extract_legacy(cand_text)
        ref, ambiguous, _s2 = extract_legacy(ref_text)

    if not ref:
        print("%s 基准里没解析出任何指标（%s）——格式不可用" % (FAIL, ref_path))
        return 2

    rows, npass, nfail, extra = compare(cand, ref, a.tol)

    if a.json:
        print(json.dumps({
            "candidate": a.candidate, "reference": ref_path, "mode": mode,
            "pass": npass, "fail": nfail, "tol": a.tol,
            "rows": [{"status": r[0], "key": r[1], "got": r[2], "ref": r[3], "dev": r[4]} for r in rows],
            "extra_keys": extra,
        }, ensure_ascii=False, indent=2))
        return 0 if nfail == 0 else 1

    print("[PF-CHECK] 候选 : %s" % a.candidate)
    print("[PF-CHECK] 基准 : %s" % ref_path)
    print("[PF-CHECK] 解析 : %s，命中 %d 个指标" % (mode, len(ref)))
    print("")
    for status, key, got, refv, dev in rows:
        print("%s  %-14s got %-12s ref %-12s dev %s" % (status, key, got, refv, dev))
    if extra:
        print("%s 基准中无对应项: %s（可能是新加的指标，需同步 expected/）" % (INFO, extra[:6]))
    if ambiguous:
        print("%s 旧格式歧义行 %d 条（右侧含多个数字，按向量比对；若其中混有注释数字会引入假判据）:" % (WARN, len(ambiguous)))
        for label, rhs in ambiguous[:3]:
            print("       %s = %s" % (label, rhs[:60]))
    print("")
    print("[SUM] %d/%d PASS%s" % (npass, npass + nfail,
                                 "  → 结论: 与基准一致" if nfail == 0 else "  → 结论: 存在 %.0f%% 偏差项，逐条看上面" % (100.0 * nfail / (npass + nfail))))
    return 0 if nfail == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
