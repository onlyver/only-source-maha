## Coder are here

import os
from os import getenv
from dotenv import load_dotenv

if os.path.exists("local.env"):
    load_dotenv("local.env")

load_dotenv()


def _env(key, default=None):
    """dotenv/local.env 里写了 KEY= 空串时，仍按未设置处理，以便回落到默认值。"""
    v = getenv(key)
    if v is None or (isinstance(v, str) and v.strip() == ""):
        return default
    return v


def _env_int(key, default):
    return int(_env(key, default))


admins = {}
SESSION_NAME = _env("SESSION_NAME", "") or ""
BOT_TOKEN = _env("BOT_TOKEN")
BOT_NAME = _env("BOT_NAME")
API_ID = _env_int("API_ID", "8186557")
API_HASH = _env("API_HASH", "efd77b34c69c164ce158037ff5a0d117")
OWNER_NAME = _env("OWNER_NAME", "Shubhanshu")
ALIVE_NAME = _env("ALIVE_NAME", "Null")
BOT_IMG = _env("BOT_IMG")
ASSISTANT_USERNAME = _env("ASSISTANT_USERNAME", "YurikoPlugin")
BOT_USERNAME = _env("BOT_USERNAME", "YurikoRobot")
ASSISTANT_NAME = _env("ASSISTANT_NAME", "null")
GROUP_SUPPORT = _env("GROUP_SUPPORT", "PmPermit")
UPDATES_CHANNEL = _env("UPDATES_CHANNEL", "BotDuniya")
SUDO_USERS = list(map(int, (_env("SUDO_USERS", "0") or "0").split()))
COMMAND_PREFIXES = list((_env("COMMAND_PREFIXES", "/ ! .") or "/ ! .").split())
ALIVE_IMG = _env("ALIVE_IMG", "https://telegra.ph/file/66d20566acacf826372d7.jpg")
DURATION_LIMIT = _env_int("DURATION_LIMIT", "60")
UPSTREAM_REPO = _env("UPSTREAM_REPO", "https://telegra.ph/file/66d20566acacf826372d7.jpg")
IMG_1 = _env("IMG_1", "https://telegra.ph/file/66d20566acacf826372d7.jpg")
IMG_2 = _env("IMG_2", "https://telegra.ph/file/66d20566acacf826372d7.jpg")
IMG_3 = _env("IMG_3", "https://telegra.ph/file/66d20566acacf826372d7.jpg")
IMG_4 = _env("IMG_4", "https://telegra.ph/file/66d20566acacf826372d7.jpg")
IMG_5 = _env("IMG_5", "https://telegra.ph/file/66d20566acacf826372d7.jpg")
IMG_6 = _env("IMG_6", "https://telegra.ph/file/66d20566acacf826372d7.jpg")
