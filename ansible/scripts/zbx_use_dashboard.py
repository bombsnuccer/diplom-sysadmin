#!/usr/bin/env python3
import json, urllib.request

URL = "http://127.0.0.1/zabbix/api_jsonrpc.php"

def call(method, params, token=None):
    headers = {"Content-Type": "application/json-rpc"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(
        URL,
        data=json.dumps({"jsonrpc": "2.0", "method": method, "params": params, "id": 1}).encode(),
        headers=headers,
    )
    res = json.loads(urllib.request.urlopen(req, timeout=30).read().decode())
    if "error" in res:
        raise RuntimeError(res["error"])
    return res["result"]

token = call("user.login", {"username": "Admin", "password": "zabbix"})

old = call("dashboard.get", {"filter": {"name": ["USE Metrics (Diplom)"]}}, token)
if old:
    call("dashboard.delete", [d["dashboardid"] for d in old], token)

def graph_widget(name, x, y, w, h, datasets, lefty_max=None):
    fields = [
        {"type": 0, "name": "problems", "value": 1},
        {"type": 0, "name": "legend", "value": 1},
    ]
    if lefty_max is not None:
        fields.append({"type": 1, "name": "lefty_min", "value": "0"})
        fields.append({"type": 1, "name": "lefty_max", "value": str(lefty_max)})
    for idx, (host_pat, item_pat, color) in enumerate(datasets):
        fields.extend([
            {"type": 1, "name": f"ds.{idx}.hosts.0", "value": host_pat},
            {"type": 1, "name": f"ds.{idx}.items.0", "value": item_pat},
            {"type": 1, "name": f"ds.{idx}.color", "value": color},
            {"type": 0, "name": f"ds.{idx}.width", "value": 2},
            {"type": 0, "name": f"ds.{idx}.fill", "value": 2},
        ])
    return {
        "type": "svggraph",
        "name": name,
        "x": x, "y": y, "width": w, "height": h,
        "fields": fields,
    }

top_use_widget = {
    "type": "tophosts",
    "name": "USE Summary & Thresholds (CPU / RAM / Disk)",
    "x": 0, "y": 0, "width": 72, "height": 5,
    "fields": [
        {"type": 1, "name": "columns.0.name", "value": "Host"},
        {"type": 0, "name": "columns.0.data", "value": 2},
        {"type": 1, "name": "columns.0.base_color", "value": ""},
        {"type": 1, "name": "columns.1.name", "value": "CPU Utilization (%)"},
        {"type": 0, "name": "columns.1.data", "value": 1},
        {"type": 1, "name": "columns.1.item", "value": "CPU utilization"},
        {"type": 0, "name": "columns.1.display", "value": 2},
        {"type": 1, "name": "columns.1.min", "value": "0"},
        {"type": 1, "name": "columns.1.max", "value": "100"},
        {"type": 1, "name": "columns.1.base_color", "value": "4CAF50"},
        {"type": 1, "name": "columns.1.thresholds.0.threshold", "value": "70"},
        {"type": 1, "name": "columns.1.thresholds.0.color", "value": "FFC107"},
        {"type": 1, "name": "columns.1.thresholds.1.threshold", "value": "85"},
        {"type": 1, "name": "columns.1.thresholds.1.color", "value": "F44336"},
        {"type": 1, "name": "columns.2.name", "value": "RAM Utilization (%)"},
        {"type": 0, "name": "columns.2.data", "value": 1},
        {"type": 1, "name": "columns.2.item", "value": "Memory utilization"},
        {"type": 0, "name": "columns.2.display", "value": 2},
        {"type": 1, "name": "columns.2.min", "value": "0"},
        {"type": 1, "name": "columns.2.max", "value": "100"},
        {"type": 1, "name": "columns.2.base_color", "value": "2196F3"},
        {"type": 1, "name": "columns.2.thresholds.0.threshold", "value": "75"},
        {"type": 1, "name": "columns.2.thresholds.0.color", "value": "FFC107"},
        {"type": 1, "name": "columns.2.thresholds.1.threshold", "value": "90"},
        {"type": 1, "name": "columns.2.thresholds.1.color", "value": "F44336"},
        {"type": 1, "name": "columns.3.name", "value": "Disk / Utilization (%)"},
        {"type": 0, "name": "columns.3.data", "value": 1},
        {"type": 1, "name": "columns.3.item", "value": "FS [/]: Space: Used, in %"},
        {"type": 0, "name": "columns.3.display", "value": 2},
        {"type": 1, "name": "columns.3.min", "value": "0"},
        {"type": 1, "name": "columns.3.max", "value": "100"},
        {"type": 1, "name": "columns.3.base_color", "value": "009688"},
        {"type": 1, "name": "columns.3.thresholds.0.threshold", "value": "80"},
        {"type": 1, "name": "columns.3.thresholds.0.color", "value": "FFC107"},
        {"type": 1, "name": "columns.3.thresholds.1.threshold", "value": "90"},
        {"type": 1, "name": "columns.3.thresholds.1.color", "value": "F44336"},
        {"type": 0, "name": "order_column", "value": 1},
        {"type": 0, "name": "order", "value": 2},
        {"type": 0, "name": "count", "value": 10},
    ],
}

widgets = [
    top_use_widget,
    graph_widget("CPU: Utilization & Saturation (Load 1m)", 0, 5, 36, 5, [
        ("*.ru-central1.internal", "CPU utilization", "199C0D"),
        ("*.ru-central1.internal", "Load average (1m avg)", "F63100"),
    ]),
    graph_widget("RAM: Memory Utilization (%)", 36, 5, 36, 5, [
        ("*.ru-central1.internal", "Memory utilization", "2774A4"),
    ], lefty_max=100),
    graph_widget("Disk: Space Utilization / (%)", 0, 10, 36, 5, [
        ("*.ru-central1.internal", "FS [/]: Space: Used, in %", "009688"),
    ], lefty_max=100),
    graph_widget("Network: Traffic & Errors", 36, 10, 36, 5, [
        ("*.ru-central1.internal", "Interface *: Bits received", "1E88E5"),
        ("*.ru-central1.internal", "Interface *: Bits sent", "8E24AA"),
        ("*.ru-central1.internal", "Interface *: Inbound packets with errors", "E53935"),
    ]),
    graph_widget("HTTP Nginx: Requests/sec & Active Connections", 0, 15, 72, 5, [
        ("web-*.ru-central1.internal", "Nginx: Requests per second", "FB8C00"),
        ("web-*.ru-central1.internal", "Nginx: Connections active", "43A047"),
    ]),
]

res = call("dashboard.create", {
    "name": "USE Metrics (Diplom)",
    "pages": [{"name": "USE Overview", "widgets": widgets}],
}, token)
print("Dashboard recreated:", res)
