-- winbox:// URL scheme handler for macOS.
--
-- Registered via CFBundleURLTypes (see install.sh). When a winbox:// link is opened,
-- macOS calls this handler with the full URL, e.g.  winbox://admin@192.168.88.1
-- We parse host + username (NEVER a password) and launch WinBox with them.
--
-- WinBox 4 CLI is positional:  WinBox <connect-to> [<username>] [<password>] [<workspace>]
-- We pass only host + username.

on open location this_URL
	set theURL to this_URL

	-- strip the scheme
	if theURL starts with "winbox://" then
		set theURL to text 10 thru -1 of theURL
	else if theURL starts with "winbox:" then
		set theURL to text 8 thru -1 of theURL
	end if

	-- strip a trailing slash some browsers append
	if theURL ends with "/" then set theURL to text 1 thru -2 of theURL
	if theURL is "" then return

	set theUser to ""
	set theHost to theURL

	-- split user@host
	if theHost contains "@" then
		set AppleScript's text item delimiters to "@"
		set theUser to text item 1 of theHost
		set theHost to text item 2 of theHost
		set AppleScript's text item delimiters to ""
	end if

	-- defensively drop any password (user:pass) - keep only the username
	if theUser contains ":" then
		set AppleScript's text item delimiters to ":"
		set theUser to text item 1 of theUser
		set AppleScript's text item delimiters to ""
	end if

	if theHost is "" then return

	set theCmd to "open -a WinBox --args " & quoted form of theHost
	if theUser is not "" then set theCmd to theCmd & " " & quoted form of theUser
	do shell script theCmd
end open location
