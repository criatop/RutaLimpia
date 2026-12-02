import json
import os
import urllib.request
from datetime import datetime


def _valid(body):
    try:
        data = json.loads(body)
    except (ValueError, TypeError):
        return None
    if not isinstance(data.get("solicitudId"), str) or not data["solicitudId"]:
        return None
    if not isinstance(data.get("estado"), str) or not data["estado"]:
        return None
    try:
        datetime.fromisoformat(data["timestamp"])
    except (KeyError, ValueError, TypeError):
        return None
    return data


def lambda_handler(event, context):
    failures = []
    url = os.environ.get("SOLICITUDES_URL")
    for record in event.get("Records", []):
        data = _valid(record.get("body"))
        if data is None:
            failures.append({"itemIdentifier": record["messageId"]})
            continue
        if url:
            try:
                req = urllib.request.Request(
                    url,
                    data=json.dumps(data).encode("utf-8"),
                    headers={"Content-Type": "application/json"},
                    method="POST",
                )
                with urllib.request.urlopen(req, timeout=5):
                    pass
            except Exception:
                failures.append({"itemIdentifier": record["messageId"]})
    return {"batchItemFailures": failures}
