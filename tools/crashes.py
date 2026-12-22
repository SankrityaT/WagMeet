#!/usr/bin/env python3
"""Prints why the app fell over in the simulator, if it did."""
import glob, json, os

for path in sorted(glob.glob(os.path.expanduser("~/Library/Logs/DiagnosticReports/WagMeet*.ips")), key=os.path.getmtime)[-3:]:
    try:
        _, body = open(path).read().split("\n", 1)
        crash = json.loads(body)
    except Exception as error:
        print("CRASH unreadable", path, error)
        continue
    print("CRASH", os.path.basename(path), json.dumps(crash.get("exception")), json.dumps(crash.get("termination"))[:300])
    print("CRASH says", json.dumps(crash.get("asi"))[:1500])
    images = crash.get("usedImages", [])
    thread = crash.get("threads", [{}])[crash.get("faultingThread", 0)]
    print("CRASH thread", crash.get("faultingThread"), thread.get("name"), thread.get("queue"))
    for frame in (crash.get("lastExceptionBacktrace") or [])[:24] + [None] + thread.get("frames", [])[:44]:
        if frame is None:
            print("CRASH --")
            continue
        index = frame.get("imageIndex", -1)
        image = images[index].get("name", "?") if 0 <= index < len(images) else "?"
        print("CRASH  ", image, frame.get("symbol", hex(frame.get("imageOffset", 0)))[:220], f"{frame.get('sourceFile', '')}:{frame.get('sourceLine', '')}")
