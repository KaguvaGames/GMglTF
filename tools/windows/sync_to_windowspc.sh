#!/bin/bash
# Copies the repo's sources (no build outputs) from the laptop to the Windows PC (C:\Github\GMglTF).
cd "$(dirname "$0")/../.."
ssh windowspc 'rmdir /s /q C:\Github\GMglTF\source\GMglTF_gml\objects C:\Github\GMglTF\source\GMglTF_gml\scripts' 2>/dev/null
tar cf - --exclude=out --exclude='_work*' --exclude=_dl --exclude=.git source tools | ssh windowspc "cd /d C:\Github\GMglTF && tar xf -" 2>/dev/null
