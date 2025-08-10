#!/bin/bash

# 更新并安装必需的工具
pkg update && pkg upgrade -y
pkg install python git curl -y
pip install --upgrade pip
pip install telethon python-dotenv requests

# 下载脚本文件
echo "下载 bot 脚本文件..."
mkdir -p ~/telegram_bot
cd ~/telegram_bot

cat << EOF > bot_forwarder.py
import os
import asyncio
import requests
from telethon import TelegramClient, events
from dotenv import load_dotenv

load_dotenv()

API_ID = int(os.getenv("API_ID"))
API_HASH = os.getenv("API_HASH")
BOT_TOKEN = os.getenv("BOT_TOKEN")
CHAT_ID = int(os.getenv("CHAT_ID"))

client = TelegramClient('session', API_ID, API_HASH)

BOT_API = f"https://api.telegram.org/bot{BOT_TOKEN}"

def bot_send_message(text):
    try:
        resp = requests.post(f"{BOT_API}/sendMessage", data={
            "chat_id": CHAT_ID,
            "text": text
        })
        return resp.ok
    except Exception as e:
        print(f"发送消息失败: {e}")
        return False

def bot_send_file(file_path, caption=""):
    try:
        with open(file_path, "rb") as f:
            files = {"document": f}
            data = {"chat_id": CHAT_ID, "caption": caption}
            resp = requests.post(f"{BOT_API}/sendDocument", data=data, files=files)
            return resp.ok
    except Exception as e:
        print(f"发送文件失败: {e}")
        return False

@client.on(events.NewMessage(from_users=CHAT_ID))
async def handler(event):
    text = event.raw_text.strip()
    if text.startswith("https://t.me/") or text.startswith("t.me/"):
        await process_link(text)
    else:
        bot_send_message("请发送有效的 Telegram 消息链接。")

async def process_link(link):
    try:
        parts = link.split('/')
        msg_id = int(parts[-1])
        channel_part = '/'.join(parts[:-1])

        entity = await client.get_entity(channel_part)
        msg = await client.get_messages(entity, ids=msg_id)
        if msg.media:
            file_path = await msg.download_media()
            bot_send_file(file_path, caption="来自频道的媒体文件")
            os.remove(file_path)
        else:
            bot_send_message("这条消息没有媒体内容。")
    except Exception as e:
        bot_send_message(f"处理链接时出错: {e}")

async def main():
    print("机器人后台启动，等待你的消息链接...")
    await client.start()
    await client.run_until_disconnected()

if __name__ == "__main__":
    asyncio.run(main())
EOF

# 创建 .env 配置文件
echo "请输入你的 API ID:"
read API_ID
echo "请输入你的 API Hash:"
read API_HASH
echo "请输入你的 Bot Token:"
read BOT_TOKEN
echo "请输入你的 Chat ID:"
read CHAT_ID

cat << EOF > .env
API_ID=$API_ID
API_HASH=$API_HASH
BOT_TOKEN=$BOT_TOKEN
CHAT_ID=$CHAT_ID
EOF

echo "安装完毕！"
echo "运行以下命令启动脚本："
echo "python ~/telegram_bot/bot_forwarder.py"
