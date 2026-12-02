import json
import unittest
from unittest.mock import patch, MagicMock

import handler


def record(mid, body):
    return {"messageId": mid, "body": json.dumps(body) if isinstance(body, dict) else body}


class HandlerTest(unittest.TestCase):
    def test_solo_registro_invalido_falla(self):
        event = {"Records": [
            record("ok", {"solicitudId": "F-1", "estado": "PENDIENTE", "timestamp": "2026-11-29T10:00:00"}),
            record("bad", "{malformed"),
        ]}
        result = handler.lambda_handler(event, None)
        self.assertEqual(result["batchItemFailures"], [{"itemIdentifier": "bad"}])

    def test_post_si_hay_url(self):
        event = {"Records": [
            record("ok", {"solicitudId": "F-2", "estado": "PENDIENTE", "timestamp": "2026-11-29T10:00:00"})
        ]}
        response = MagicMock()
        response.__enter__ = lambda self: self
        response.__exit__ = lambda self, *args: False
        with patch.dict("os.environ", {"SOLICITUDES_URL": "http://ms-solicitudes/asignaciones"}),              patch("urllib.request.urlopen", return_value=response) as opener:
            result = handler.lambda_handler(event, None)
        self.assertEqual(result["batchItemFailures"], [])
        opener.assert_called_once()
        request = opener.call_args.args[0]
        self.assertEqual(request.get_method(), "POST")
        self.assertEqual(json.loads(request.data)["solicitudId"], "F-2")


if __name__ == "__main__":
    unittest.main()
