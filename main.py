import os
import asyncio
from aiogram import Bot, Dispatcher, F
from aiogram.filters import CommandStart
from aiogram.types import Message

TOKEN = "8651135126:AAHazDTMLAwHaP6IVjQc9FDXuTsTCjLl9Tk"

bot = Bot(token=TOKEN)
dp = Dispatcher()

@dp.message(CommandStart())
async def start(message: Message):
    await message.answer("На связи. Жду команд.")

@dp.message(F.text)
async def echo(message: Message):
    await message.answer(f"Принято: {message.text}")

async def main():
    await bot.delete_webhook(drop_pending_updates=True)
    await dp.start_polling(bot)

if __name__ == "__main__":
    asyncio.run(main())
