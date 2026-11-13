-- winbox:// URL scheme handler for macOS.
--
-- Registered via CFBundleURLTypes (see install.sh). When a winbox:// link is opened,
-- macOS calls this handler with the full URL, e.g.  winbox://admin@192.168.88.1
-- We parse host + username and launch WinBox with them. A password in the link is
-- passed on only when ~/Library/Application Support/winbox-helper/allow-password
-- exists (install.sh --allow-password); otherwise it is dropped.
--
-- WinBox 4 CLI is positional:  WinBox <connect-to> [<username>] [<password>] [<workspace>]
-- We pass host (+ port when given), username and, when allowed, the password.

use AppleScript version "2.4"
use framework "Foundation"
use scripting additions

on open location this_URL
	set theURL to this_URL as text

	-- strip the scheme, whatever its case
	ignoring case
		if theURL starts with "winbox://" then
			set theURL to text 10 thru -1 of theURL
		else if theURL starts with "winbox:" then
			set theURL to text 8 thru -1 of theURL
		end if
	end ignoring

	-- keep only the authority: drop any path, query or fragment
	repeat with sep in {"/", "?", "#"}
		set AppleScript's text item delimiters to (sep as text)
		set theURL to text item 1 of theURL
	end repeat
	set AppleScript's text item delimiters to ""
	if theURL is "" then return

	-- user@host, split at the LAST "@" (an "@" in a username arrives encoded)
	set theUser to ""
	set theHost to theURL
	set AppleScript's text item delimiters to "@"
	set parts to text items of theURL
	if (count of parts) > 1 then
		set theHost to item -1 of parts
		set theUser to (items 1 thru -2 of parts) as text
	end if
	set AppleScript's text item delimiters to ""

	-- "user:password": the password is kept only when this install allows it
	set thePass to ""
	if theUser contains ":" then
		set AppleScript's text item delimiters to ":"
		set userParts to text items of theUser
		set theUser to item 1 of userParts
		set thePass to (items 2 thru -1 of userParts) as text
		set AppleScript's text item delimiters to ""
	end if
	if not my passwordAllowed() then set thePass to ""

	-- the browser percent-encodes the username ("john%20doe")
	set theUser to my decode(theUser)
	set thePass to my decode(thePass)
	set theHost to my decode(theHost)

	-- Only a host name or an address, and nothing WinBox could take for an option:
	-- a value starting with "-" would reach it as a command-line switch.
	if not my validHost(theHost) then return
	-- WinBox's default port is 8291: leave it out, as the Windows handler does.
	-- Only "host:8291" or "[v6]:8291"; a bare IPv6 address has more than one ":".
	if theHost ends with ":8291" then
		set bareHost to text 1 thru -6 of theHost
		if theHost ends with "]:8291" or bareHost does not contain ":" then set theHost to bareHost
	end if
	if theUser starts with "-" then return
	-- WinBox takes the password as the third argument, so it needs a username before
	-- it. One starting with "-" could be read as an option: WinBox opens without it then.
	if theUser is "" or thePass starts with "-" or my hasControl(thePass) then set thePass to ""

	-- -n: a WinBox that is already running ignores --args; a new instance gets them
	set theCmd to "open -n -a WinBox --args " & quoted form of theHost
	if theUser is not "" then set theCmd to theCmd & " " & quoted form of theUser
	if thePass is not "" then set theCmd to theCmd & " " & quoted form of thePass
	do shell script theCmd
end open location

on decode(s)
	if s is "" then return ""
	set d to (current application's NSString's stringWithString:s)'s stringByRemovingPercentEncoding()
	if d is missing value then return s
	return d as text
end decode

on passwordAllowed()
	set f to (POSIX path of (path to home folder)) & "Library/Application Support/winbox-helper/allow-password"
	return (current application's NSFileManager's defaultManager()'s fileExistsAtPath:f) as boolean
end passwordAllowed

on hasControl(s)
	repeat with c in (characters of s)
		if (id of (c as text)) < 32 or (id of (c as text)) = 127 then return true
	end repeat
	return false
end hasControl

on validHost(h)
	if h is "" or h starts with "-" then return false
	set allowed to "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-:[]"
	considering case
		repeat with c in (characters of h)
			if allowed does not contain (c as text) then return false
		end repeat
	end considering
	return true
end validHost
