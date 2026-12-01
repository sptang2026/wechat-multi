-- 微信多开安装器（双击运行）
-- 编进 App：osacompile -o 微信双开安装器.app assets/installer.applescript
on run
	set myPath to POSIX path of (path to me)
	set resDir to myPath & "Contents/Resources/"
	set testFlag to "/tmp/wx-installer-test.flag"
	set isTest to false
	try
		do shell script "test -f " & quoted form of testFlag
		set isTest to true
	end try

	if not isTest then
		try
			do shell script "test -d /Applications/WeChat.app"
		on error
			display dialog "没有找到 /Applications/WeChat.app" & return & return & "请先从 App Store 或 mac.weixin.qq.com 安装微信，再运行本安装器。" buttons {"好"} default button 1 with icon stop with title "微信多开"
			return
		end try
	end if

	set colorNames to {"保留微信原版绿色", "红", "橙", "黄", "绿", "青", "蓝", "紫"}
	set colorKeys to {"original", "red", "orange", "yellow", "green", "cyan", "blue", "purple"}
	set choice to "保留微信原版绿色"

	if not isTest then
		set ch to choose from list colorNames with prompt "选择第二个微信的图标颜色" & return & "（默认保留微信原版绿色，靠颜色区分两个微信）" default items {"保留微信原版绿色"} with title "微信多开"
		if ch is false then return
		set choice to item 1 of ch
		display dialog "即将在你的 Mac 上生成第二个微信：" & return & return & "图标颜色：" & choice & return & "占用空间：约 700MB" & return & "用时：1–2 分钟" & return & return & "官方微信 /Applications/WeChat.app 不会被修改。" buttons {"取消", "开始安装"} default button "开始安装" with icon note with title "微信多开"
		if button returned of result is "取消" then return
	end if

	set preset to "original"
	repeat with i from 1 to count of colorNames
		if item i of colorNames is choice then set preset to item i of colorKeys
	end repeat

	set extra to ""
	if preset is "original" then
		set extra to " --icon original"
	else
		set extra to " --preset " & preset
	end if

	set appsDir to "/Applications"
	if isTest then
		set appsDir to "/tmp/wx-installer-test-out"
		do shell script "mkdir -p /tmp/wx-installer-test-out"
	end if

	set cmd to "cd " & quoted form of resDir & " && APPS_DIR=" & quoted form of appsDir & " WECHAT_NONINTERACTIVE=1 ./install.command --no-ask" & extra & " 2>&1"

	try
		set outTxt to do shell script cmd
		set okFlag to true
	on error errMsg
		set outTxt to errMsg
		set okFlag to false
	end try

	if isTest then
		do shell script "printf %s " & quoted form of outTxt & " > /tmp/wx-installer-result.txt"
		return
	end if

	if okFlag then
		set r to display dialog "安装完成。" & return & return & "/Applications/微信.app 已经生成，可以和官方微信同时登录两个账号。" & return & return & "首次打开若提示「无法验证开发者」，右键点它 → 打开。" buttons {"好", "立即打开"} default button "立即打开" with icon note with title "微信多开"
		if button returned of r is "立即打开" then
			do shell script "open " & quoted form of "/Applications/微信.app"
		end if
	else
		display dialog "安装失败：" & return & return & outTxt buttons {"好"} default button 1 with icon stop with title "微信多开"
	end if
end run
