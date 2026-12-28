#!/bin/bash
set -e

# Сборка окна с кнопкой в macOS-приложение (бандл HelloMac.app).
# Запуск: ./build.sh  ->  open HelloMac.app

rm -rf HelloMac.app
mkdir -p HelloMac.app/Contents/MacOS

cp Info.plist HelloMac.app/Contents/Info.plist

swiftc main.swift -o HelloMac.app/Contents/MacOS/HelloMacApp
chmod +x HelloMac.app/Contents/MacOS/HelloMacApp

echo "Готово: HelloMac.app"
echo "Запуск:  open HelloMac.app"
