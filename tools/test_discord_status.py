"""Offline regression tests for the Discord status updater."""

import io
import json
import os
from email.message import Message
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from urllib.error import HTTPError

import discord_status


HOOK = "https://discord.com/api/webhooks/123456789012345678/fake-test"
MID = "234567890123456789"
NEW_MID = "345678901234567890"
START = 1_800_000_000


def failure(status, body, **headers):
    msg = Message()
    msg["Content-Type"] = "text/html" if isinstance(body, str) else "application/json"
    for key, value in headers.items():
        msg[key] = value
    data = body if isinstance(body, str) else json.dumps(body)
    return HTTPError(f"{HOOK}/messages/{MID}", status, "test", msg, io.BytesIO(data.encode()))


def success(mid):
    response = io.BytesIO(json.dumps({"id": mid}).encode())
    response.status = 200
    response.headers = Message()
    response.headers["Content-Type"] = "application/json"
    return response


class LayoutTests(unittest.TestCase):
    def test_only_the_live_card_and_join_buttons_remain(self):
        state = {"servers": [{"id": "test", "playing": 5, "maxPlayers": 16}], "reign": None, "last": None}
        with patch.dict(discord_status._slow, state):
            embeds, png, components = discord_status.card({"playing": 5, "maxPlayers": 16})
        self.assertEqual(len(embeds), 1)
        self.assertEqual(embeds[0]["image"]["url"], "attachment://status.png")
        self.assertNotIn("footer", embeds[0])
        self.assertTrue(png.startswith(b"\x89PNG"))
        links = components[0]["components"]
        self.assertEqual(links[0]["url"], discord_status.GAME_URL)
        self.assertEqual(links[1]["url"], discord_status.join_link("test"))


    def test_every_kind_of_card_can_be_drawn(self):
        reigns = [None, {"name": "A Very Long Name For A Faction", "tag": "LONG", "c1": "1f6b4a", "c2": "f2d16b",
                         "pat": "royalcrown_canton", "members": 1},
                  {"name": "\u9f8d", "tag": "", "c1": "bad", "c2": None, "pat": "unknown"}]
        for reign in reigns:
            for count in (0, 1, 3, 30):
                servers = [{"id": str(i), "playing": i * 7, "maxPlayers": 200} for i in range(count)]
                png = discord_status.status_png({"playing": count, "visits": 1234567}, servers, reign, "On the throne")
                self.assertTrue(png.startswith(b"\x89PNG"))
                self.assertLess(len(png), 1_000_000)


class DiscordStatusTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.addCleanup(os.chdir, os.getcwd())
        os.chdir(tmp.name)
        self.id_file = Path(".status/message_id")
        self.id_file.parent.mkdir()
        self.id_file.write_text(MID, encoding="utf-8")
        env = dict(HOOK=HOOK, ID_FILE=str(self.id_file), MESSAGE_ID=MID, EVERY="10", RUN_FOR="0")
        self.start(patch.dict(os.environ, env, clear=True))
        self.now = self.start(patch("time.time", return_value=START))
        self.start(patch("time.sleep", side_effect=AssertionError("unexpected sleep")))
        self.start(patch.object(discord_status, "read_all", return_value={"playing": 5}))
        card = ([{"color": 1}], b"mockpng", [])
        self.card = self.start(patch.object(discord_status, "card", return_value=card))
        self.http = self.start(patch("urllib.request.urlopen"))

    def start(self, patcher):
        self.addCleanup(patcher.stop)
        return patcher.start()

    def check_calls(self, methods, mid=MID):
        requests = [call.args[0] for call in self.http.call_args_list]
        self.assertEqual([req.get_method() for req in requests], methods)
        for req in requests:
            path = req.full_url.split("?", 1)[0]
            self.assertEqual(path, HOOK if req.get_method() == "POST" else f"{HOOK}/messages/{MID}")
        self.assertEqual(self.id_file.read_text(encoding="utf-8").strip(), mid)

    def check_cooldown(self, error, delay):
        self.http.side_effect = [error, success(MID)]
        discord_status.main()
        self.check_calls(["PATCH"])
        self.now.return_value = START + delay - 1
        discord_status.main()
        self.check_calls(["PATCH"])
        self.now.return_value = START + delay + 2
        discord_status.main()
        self.check_calls(["PATCH", "PATCH"])

    def test_json_retry_after_wins(self):
        self.check_cooldown(failure(429, {"retry_after": 120}, **{"Retry-After": "30"}), 120)

    def test_http_retry_after_wins_unless_bucket_exhausted(self):
        headers = {"Retry-After": "90", "X-RateLimit-Reset-After": "180", "X-RateLimit-Remaining": "1"}
        self.check_cooldown(failure(429, {"retry_after": 30}, **headers), 90)

    def test_exhausted_bucket_reset_wins(self):
        headers = {"Retry-After": "90", "X-RateLimit-Reset-After": "180", "X-RateLimit-Remaining": "0"}
        self.check_cooldown(failure(429, {"retry_after": 30}, **headers), 180)

    def test_html_rate_limit(self):
        self.check_cooldown(failure(429, "<html>Slow down</html>", **{"Retry-After": "120"}), 120)

    def test_bad_delay_is_finite(self):
        self.check_cooldown(failure(429, {"retry_after": "NaN"}, **{"Retry-After": "-7"}), 60)

    def test_success_can_exhaust_a_bucket(self):
        result = success(MID)
        result.headers["X-RateLimit-Remaining"] = "0"
        result.headers["X-RateLimit-Reset-After"] = "41.2"
        self.check_cooldown(result, 42)

    def test_new_post_waits_after_429(self):
        del os.environ["MESSAGE_ID"]
        self.id_file.unlink()
        self.http.side_effect = [failure(429, {"retry_after": 79.9}), success(NEW_MID)]
        discord_status.main()
        self.now.return_value = START + 79
        discord_status.main()
        self.assertEqual(self.http.call_count, 1)
        self.assertFalse(self.id_file.exists())
        self.now.return_value = START + 81
        discord_status.main()
        self.check_calls(["POST", "POST"], NEW_MID)

    def test_long_delay_in_loop_and_changed_card(self):
        os.environ["RUN_FOR"] = "151"
        def advance(seconds):
            self.now.return_value += seconds
        discord_status.time.sleep.side_effect = advance
        self.http.side_effect = [failure(429, {"retry_after": 120}), success(MID), success(MID)]
        self.card.side_effect = [
            ([{}], b"new" if i >= 3 else b"old", []) for i in range(5)
        ]
        discord_status.main()
        self.assertEqual(discord_status.time.sleep.call_args_list[0].args, (120,))
        self.assertEqual(self.card.call_count, 5)
        self.check_calls(["PATCH", "PATCH", "PATCH"])

    def test_pinned_missing_message_is_not_reposted_on_each_run(self):
        self.http.side_effect = [failure(404, {"code": 10008})]
        discord_status.main()
        self.check_calls(["PATCH"])

    def test_deleted_message_is_replaced(self):
        del os.environ["MESSAGE_ID"]
        self.http.side_effect = [failure(404, {"code": 10008}), success(NEW_MID)]
        discord_status.main()
        self.check_calls(["PATCH", "POST"], NEW_MID)

    def test_unknown_webhook_does_not_create_message(self):
        del os.environ["MESSAGE_ID"]
        self.http.side_effect = [failure(404, {"code": 10015})]
        discord_status.main()
        self.check_calls(["PATCH"])


if __name__ == "__main__":
    unittest.main()
