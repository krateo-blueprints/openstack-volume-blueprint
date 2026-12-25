#!/usr/bin/env python3
"""Every template line that calls `lookup` must be one of the lines listed here, exactly. The ConfigMaps the chart reads from the
platform namespace are named by this chart: the binding by the release's own namespace, the others by a literal. A name taken from a
value, directly or through a variable set one line earlier, is not on the list and fails the check.

Usage: check-lookups.py --self-test    planted lines must be refused, the listed ones accepted
       check-lookups.py <templates dir>
"""
import pathlib, re, sys

ALLOWED = {
    '{{- $b := lookup "v1" "ConfigMap" "krateo-system" (printf "project-binding-%s" .Release.Namespace) -}}',
    '{{- $cm := lookup "v1" "ConfigMap" "krateo-system" "cmp-tag-properties" }}',
    '{{- $live := lookup (printf "%s/v3-0" .Values.kog.resourceGroup) "Volume" .Release.Namespace (include "openstack-volume.name" .) -}}',
    '{{- $obj := lookup (printf "%s/v3-0" .Values.kog.resourceGroup) "Volume" .Release.Namespace (include "openstack-volume.name" .) -}}',
    '{{- $s := lookup "v1" "ConfigMap" "krateo-system" "cmp-project-binding-settings" -}}',
    '{{- $self := lookup $g.compositionApiVersion $g.compositionKind $.Release.Namespace $g.compositionName }}',
}
CALL = re.compile(r"(:= |\()lookup ")


def bad_lines(text):
    out = []
    for n, line in enumerate(text.splitlines(), 1):
        s = line.strip()
        if CALL.search(s) and "{{" in s and not s.startswith("{{- /*") and s not in ALLOWED:
            out.append((n, s))
    return out


def self_test():
    planted = {
        "a name from a value on the same line": '{{- $b := lookup "v1" "ConfigMap" "krateo-system" (printf "project-binding-%s" .Values.something) -}}',
        "a name from a variable set one line earlier": '{{- $n := .Values.x -}}\n{{- $b := lookup "v1" "ConfigMap" "krateo-system" $n -}}',
        "another namespace": '{{- $b := lookup "v1" "ConfigMap" "other" "cmp-project-binding-settings" -}}',
    }
    for what, text in planted.items():
        if not bad_lines(text):
            sys.exit(f"FAIL the check does not catch: {what}")
        print(f"PASS planted and refused: {what}")
    for s in sorted(ALLOWED):
        if bad_lines(s):
            sys.exit(f"FAIL a listed line is refused: {s}")
    print("PASS every listed line is accepted")


if sys.argv[1:] == ["--self-test"]:
    self_test()
    sys.exit(0)
bad = [(str(f), n, s) for f in sorted(pathlib.Path(sys.argv[1]).glob("*")) if f.is_file() for n, s in bad_lines(f.read_text())]
for f, n, s in bad:
    print(f"::error file={f},line={n}::a lookup that is not on the list of allowed lines: {s}")
sys.exit(1 if bad else 0)
