class_name Quit

# What the Quit buttons do. A web page can't close itself, so in a browser it
# goes back to Jet Yeh's site instead (the whole page, if the game is embedded
# in one of its pages, and just the game's frame if the browser won't allow it).

const WEB_HOME := "https://jetyehs.github.io"

static func game(tree: SceneTree) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { window.top.location.href = '%s'; } catch (e) { window.location.href = '%s'; }" % [WEB_HOME, WEB_HOME])
	else:
		tree.quit()
