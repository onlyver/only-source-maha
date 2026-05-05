# py-tgcalls 仍从 pyrogram.errors 导入 GroupcallForbidden；个别 Pyrogram 构建若缺失则补占位避免 ImportError
import pyrogram.errors as _pyrogram_errors

if not hasattr(_pyrogram_errors, "GroupcallForbidden"):

    class GroupcallForbidden(Exception):
        ID = "GROUPCALL_FORBIDDEN"

    _pyrogram_errors.GroupcallForbidden = GroupcallForbidden

from RaiChu.config import API_HASH, API_ID, BOT_TOKEN, SESSION_NAME
from pyrogram import Client
from pytgcalls import PyTgCalls

bot = Client(
    ":memory:",
    API_ID,
    API_HASH,
    bot_token=BOT_TOKEN,
    plugins={"root": "RaiChu.Player"},
)

user = Client(
    SESSION_NAME,
    api_id=API_ID,
    api_hash=API_HASH,
)

call_py = PyTgCalls(user)
