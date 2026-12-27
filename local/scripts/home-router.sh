#!/usr/bin/env bash
# Prints the address of the router this PC uses now. It changes with the network (cable, Wi-Fi, another place).
powershell.exe -NoProfile -Command '(Get-NetIPConfiguration | Where-Object { $_.NetAdapter.Status -eq "Up" -and $_.IPv4DefaultGateway } | Select-Object -First 1).IPv4DefaultGateway[0].NextHop' | tr -d '\r'
