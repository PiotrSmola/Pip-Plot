"""Exercise the release APK offline on a disposable Android emulator."""

import argparse
import json
import re
import subprocess
import tempfile
import time
import xml.etree.ElementTree as ET
from pathlib import Path

PACKAGE = "pl.pipplot.pip_plot"
ACTIVITY = f"{PACKAGE}/.MainActivity"
DOWNLOAD = "/sdcard/Download"
BACKUP_NAME = "pip-plot-backup.json"
PLOT = "Beta garden"
BED = "Fence bed"


def adb(*args, timeout=60):
    return subprocess.run(
        ("adb", *args), timeout=timeout, capture_output=True, check=True, text=True
    ).stdout.strip()


def shell(*args, timeout=30):
    return adb("shell", *args, timeout=timeout)


def get_nodes():
    remote = "/data/local/tmp/pipplot-ui.xml"
    result = shell(f"uiautomator dump {remote} && cat {remote}")
    header, _, document = result.partition("\n")
    if not header.endswith(f"dumped to: {remote}"):
        raise ET.ParseError(header)
    return list(ET.fromstring(document).iter("node"))


def labels(node):
    return {
        line.strip().casefold()
        for attr in ("text", "content-desc", "hint")
        for line in node.get(attr, "").splitlines()
        if line.strip()
    }


def wait_for(predicate, description, timeout=45):
    deadline = time.monotonic() + timeout
    seen = set()
    while time.monotonic() < deadline:
        try:
            nodes = get_nodes()
        except (ET.ParseError, subprocess.SubprocessError):
            time.sleep(0.5)
            continue
        seen = {value for node in nodes for value in labels(node)}
        matches = [node for node in nodes if predicate(node)]
        if matches:
            return next(
                (node for node in matches if node.get("clickable") == "true"),
                matches[0],
            )
        time.sleep(0.5)
    raise AssertionError(
        f"Could not find {description}. On-screen labels: {sorted(seen)!r}"
    )


def wait_node(label, starts_with=False, timeout=45):
    expected = label.casefold()
    return wait_for(
        lambda node: any(
            value.startswith(expected) if starts_with else value == expected
            for value in labels(node)
        ),
        repr(label),
        timeout,
    )


def tap_node(node):
    left, top, right, bottom = map(int, re.findall(r"\d+", node.attrib["bounds"]))
    shell("input", "tap", str((left + right) // 2), str((top + bottom) // 2))


def tap(label, starts_with=False):
    tap_node(wait_node(label, starts_with=starts_with))


def type_in_empty_field(value):
    # Android 11's hierarchy dump omits the hint of an empty Flutter input.
    field = wait_for(
        lambda node: node.get("class") == "android.widget.EditText"
        and not node.get("text"),
        "the first empty text field",
    )
    tap_node(field)
    shell("input", "text", value.replace(" ", "%s"))
    if "mInputShown=true" in shell("dumpsys", "input_method"):
        shell("input", "keyevent", "KEYCODE_BACK")


def launch():
    shell("am", "start", "-n", ACTIVITY)


def settings_action(label):
    tap("Settings")
    tap(label)


def record_work_and_harvest():
    tap("Journal")
    tap("Add work")
    tap("Save")
    wait_node("Watering", starts_with=True)
    tap("More")
    tap("Harvests")
    tap("Record harvest")
    type_in_empty_field("1.5")
    tap("Save")
    wait_node("1.5 kg", starts_with=True)
    tap("Overview")


def assert_offline():
    assert shell("settings", "get", "global", "airplane_mode_on") == "1"
    assert shell("settings", "get", "global", "wifi_on") == "0"


def check_backup():
    snapshot = json.loads(shell("cat", f"{DOWNLOAD}/{BACKUP_NAME}"))
    tables = snapshot["tables"]
    assert snapshot["version"] == 2, snapshot["version"]
    assert tables["plots"][0]["name"] == PLOT
    assert len(tables["seasons"]) == 2, tables["seasons"]
    assert [bed["name"] for bed in tables["beds"]] == [BED, BED]
    assert tables["plants"][0]["crop"] == "carrot", tables["plants"]
    assert {job["kind"] for job in tables["jobs"]} == {"sow", "water"}, tables["jobs"]
    assert tables["harvests"][0]["amount"] == 1.5, tables["harvests"]


def select_download(name):
    try:
        wait_node(name, timeout=5)
    except AssertionError:
        tap("Show roots")
        tap("Downloads")
        wait_node(name)

    nodes = get_nodes()
    list_view = next((node for node in nodes if "list view" in labels(node)), None)
    if list_view is not None:
        tap_node(list_view)
        nodes = get_nodes()

    # DocumentsUI rows accept keyboard activation even when they ignore
    # the touchscreen events injected by the Android 11 shell.
    for _ in range(8):
        for node in nodes:
            if node.get("focused") == "true" and any(
                child.get("text") == name for child in node.iter("node")
            ):
                shell("input", "keyevent", "KEYCODE_ENTER")
                return
        shell("input", "keyevent", "KEYCODE_DPAD_DOWN")
        nodes = get_nodes()
    raise AssertionError(f"Could not focus {name!r} in the Android file picker.")


def restore_and_check():
    print("Restoring two seasons into a clean database", flush=True)
    assert shell("pm", "clear", PACKAGE) == "Success"
    launch()
    wait_node("Create a plot")
    settings_action("Restore from a file")
    select_download(BACKUP_NAME)
    tap("Replace local data")
    tap(PLOT, starts_with=True)
    tap("Previous season", starts_with=True)
    wait_node(f"Carrot · {BED}", starts_with=True)
    tap("Journal")
    wait_node("Watering", starts_with=True)
    tap("More")
    tap("Harvests")
    wait_node("1.5 kg", starts_with=True)
    tap("Overview")


def check_invalid_backup():
    print("Checking rejection of a malformed backup", flush=True)
    with tempfile.TemporaryDirectory() as temp:
        broken = Path(temp, "pip-plot-invalid.json")
        broken.write_text('{"version":2,"tables":{}}', encoding="utf-8")
        adb("push", str(broken), f"{DOWNLOAD}/{broken.name}")
        settings_action("Restore from a file")
        select_download(broken.name)
        # The picker must return to the saved crop without an import dialog.
        # The error snackbar can expire between Android hierarchy dumps.
        wait_node(f"Carrot · {BED}", starts_with=True)
    shell("am", "force-stop", PACKAGE)
    launch()
    wait_node(f"Carrot · {BED}", starts_with=True)
    assert_offline()


def smoke(apk):
    assert adb("get-serialno").startswith("emulator-"), "Use a disposable emulator."
    assert PACKAGE not in shell("pm", "list", "packages", PACKAGE), (
        "The smoke test requires a fresh installation."
    )
    shell("input", "keyevent", "KEYCODE_WAKEUP")
    shell("wm", "dismiss-keyguard")
    shell("cmd", "connectivity", "airplane-mode", "enable")
    shell("svc", "wifi", "disable")
    assert_offline()
    adb("install", "--no-incremental", apk, timeout=120)
    launch()

    print("Creating a garden and recording a sowing offline", flush=True)
    tap("Create a plot")
    type_in_empty_field(PLOT)
    tap("Save")
    tap("Add a place")
    type_in_empty_field(BED)
    tap("Save")
    tap("More")
    tap("Crop guide")
    tap("Carrot", starts_with=True)
    tap("Add to a place")
    tap("Save")
    tap("Overview")
    wait_node(f"Carrot · {BED}", starts_with=True)
    shell("am", "force-stop", PACKAGE)
    launch()
    wait_node(f"Carrot · {BED}", starts_with=True)

    print("Recording work and a partial harvest offline", flush=True)
    record_work_and_harvest()

    print("Copying the layout and exporting through the document picker", flush=True)
    tap(PLOT, starts_with=True)
    tap("Copy layout to next season")
    settings_action("Export to a file")
    tap("Save")
    deadline = time.monotonic() + 15
    while True:
        try:
            check_backup()
            break
        except (json.JSONDecodeError, subprocess.CalledProcessError):
            if time.monotonic() >= deadline:
                raise
            time.sleep(0.5)

    restore_and_check()
    check_invalid_backup()
    print("Android beta smoke passed.", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path, help="Path to the release APK to install")
    args = parser.parse_args()
    if not args.apk.is_file():
        parser.error(f"APK file does not exist: {args.apk}")
    smoke(str(args.apk))
