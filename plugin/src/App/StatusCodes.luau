return {
	["HTTP 400 (Bad Request)"] = "A chunk arrived out of order. Start the reupload again.",
	["HTTP 401 (Unauthorized)"] = "Wrong token. In Settings, use the same access_token as config.ini.",
	["HTTP 403 (Forbidden)"] = "AntFr refused the request. Check the Host in Settings.",
	["HTTP 409 (Conflict)"] = "The plugin and AntFr.exe are different versions. Update both.",
	["HTTP 500 (Internal Server Error)"] = "Error in AntFr. Look at the AntFr.exe window.",
	["HTTP 503 (Service Unavailable)"] = "AntFr is still finishing another reupload.",
}
