ObjC.import("AppKit");

function run(argv) {
  var codexApp = argv.length > 0 ? argv[0] : "Codex";
  var cursorApp = argv.length > 1 ? argv[1] : "Cursor";
  var browserApp = argv.length > 2 ? argv[2] : "Google Chrome";

  var browserFrameOverride = { x: -243, y: -1050, width: 1920, height: 1050 };
  var cursorFrameOverride = { x: 0, y: 30, width: 720, height: 870 };
  var codexFrameOverride = { x: 640, y: 30, width: 800, height: 870 };

  var systemEvents = Application("System Events");
  systemEvents.includeStandardAdditions = true;

  function delaySeconds(value) {
    delay(value);
  }

  function rectFromScreen(screen) {
    var frame = screen.visibleFrame;
    return {
      x: Math.round(frame.origin.x),
      y: Math.round(frame.origin.y),
      width: Math.round(frame.size.width),
      height: Math.round(frame.size.height),
    };
  }

  function screens() {
    return ObjC.deepUnwrap($.NSScreen.screens).map(rectFromScreen);
  }

  function topScreen(allScreens) {
    return allScreens.slice().sort(function(a, b) {
      return b.y - a.y;
    })[0];
  }

  function bottomScreen(allScreens) {
    return allScreens.slice().sort(function(a, b) {
      return a.y - b.y;
    })[0];
  }

  function setWindowFrame(appName, frame) {
    try {
      var process = systemEvents.processes.byName(appName);
      if (!process.exists()) {
        return false;
      }
      process.frontmost = true;
      delaySeconds(0.2);
      var window = process.windows.at(0);
      if (!window.exists()) {
        return false;
      }
      window.position = [frame.x, frame.y];
      window.size = [frame.width, frame.height];
      return true;
    } catch (error) {
      return false;
    }
  }

  function layout() {
    if (
      setWindowFrame(browserApp, browserFrameOverride) &&
      setWindowFrame(codexApp, codexFrameOverride) &&
      setWindowFrame(cursorApp, cursorFrameOverride)
    ) {
      return;
    }

    var allScreens = screens();
    if (allScreens.length === 0) {
      throw new Error("No displays found");
    }

    if (allScreens.length === 1) {
      var only = allScreens[0];
      var topHalf = {
        x: only.x,
        y: only.y + Math.floor(only.height / 2),
        width: only.width,
        height: Math.ceil(only.height / 2),
      };
      var bottomHeight = Math.floor(only.height / 2);
      var leftHalf = {
        x: only.x,
        y: only.y,
        width: Math.floor(only.width / 2),
        height: bottomHeight,
      };
      var rightHalf = {
        x: only.x + Math.floor(only.width / 2),
        y: only.y,
        width: only.width - Math.floor(only.width / 2),
        height: bottomHeight,
      };
      setWindowFrame(browserApp, topHalf);
      setWindowFrame(codexApp, leftHalf);
      setWindowFrame(cursorApp, rightHalf);
      return;
    }

    var top = topScreen(allScreens);
    var bottom = bottomScreen(allScreens);
    var leftWidth = Math.floor(bottom.width / 2);
    var browserFrame = {
      x: top.x,
      y: top.y,
      width: top.width,
      height: top.height,
    };
    var codexFrame = {
      x: bottom.x,
      y: bottom.y,
      width: leftWidth,
      height: bottom.height,
    };
    var cursorFrame = {
      x: bottom.x + leftWidth,
      y: bottom.y,
      width: bottom.width - leftWidth,
      height: bottom.height,
    };

    setWindowFrame(browserApp, browserFrame);
    setWindowFrame(codexApp, codexFrame);
    setWindowFrame(cursorApp, cursorFrame);
  }

  delaySeconds(0.8);
  layout();
}
