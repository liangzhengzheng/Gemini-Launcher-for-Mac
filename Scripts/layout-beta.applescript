on run argv
    set volumeName to item 1 of argv
    with timeout of 40 seconds
        tell application "Finder"
            tell disk volumeName
                open
                delay 0.8
                set win to container window
                set current view of win to icon view
                set toolbar visible of win to false
                set statusbar visible of win to false
                set bounds of win to {180, 100, 840, 590}
                set opts to icon view options of win
                set arrangement of opts to not arranged
                set icon size of opts to 96
                set text size of opts to 12
                set label position of opts to bottom
                set background picture of opts to file ".background:install.png"
                set position of item "Gemini Launcher.app" to {156, 182}
                set position of item "Applications" to {504, 182}
                set position of item "安装与测试说明.txt" to {330, 365}
                update without registering applications
                delay 2
                close win
                delay 1
            end tell
        end tell
    end timeout
end run
