// Mouse and pixel helpers for driving macOS apps from a shell.
// Built on first use by drive.sh into scripts/bin/mac. Coordinates are screen
// points (the units of a screenshot downscaled to the main display's width).
//
//   mac click X Y          left click
//   mac rclick X Y         right click
//   mac move X Y           move the pointer only (hover)
//   mac scroll X Y DY      scroll at X,Y; negative DY scrolls down
//   mac ink FILE.png       horizontal span in px of dark pixels: tells "a field
//                          holds text" from "empty" without reading the text
//   mac width              main display's width in points, the one screencapture shoots
import AppKit
import CoreGraphics
import Foundation

let a = CommandLine.arguments
func fail(_ m: String) -> Never { FileHandle.standardError.write((m + "\n").data(using: .utf8)!); exit(2) }
guard a.count >= 2 else { fail("usage: mac click|rclick|move|scroll|ink|width ...") }

func point() -> CGPoint {
  guard a.count >= 4, let x = Double(a[2]), let y = Double(a[3]) else { fail("need X Y") }
  return CGPoint(x: x, y: y)
}
func post(_ type: CGEventType, _ p: CGPoint, _ b: CGMouseButton = .left) {
  CGEvent(mouseEventSource: CGEventSource(stateID: .hidSystemState), mouseType: type,
          mouseCursorPosition: p, mouseButton: b)?.post(tap: .cghidEventTap)
}

switch a[1] {
case "move":
  post(.mouseMoved, point())
case "click", "rclick":
  let p = point(), right = a[1] == "rclick"
  post(.mouseMoved, p, right ? .right : .left); usleep(80_000)
  post(right ? .rightMouseDown : .leftMouseDown, p, right ? .right : .left); usleep(50_000)
  post(right ? .rightMouseUp : .leftMouseUp, p, right ? .right : .left)
case "scroll":
  let p = point()
  guard a.count >= 5, let dy = Int32(a[4]) else { fail("need X Y DY") }
  post(.mouseMoved, p); usleep(80_000)
  let e = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: dy, wheel2: 0, wheel3: 0)
  e?.location = p
  e?.post(tap: .cghidEventTap)
case "ink":
  guard a.count >= 3, let img = NSImage(contentsOfFile: a[2]),
        let rep = NSBitmapImageRep(data: img.tiffRepresentation!) else { fail("need a readable PNG") }
  var lo = Int.max, hi = -1
  for x in 0..<rep.pixelsWide { for y in 0..<rep.pixelsHigh {
    if let c = rep.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB), c.brightnessComponent < 0.45 {
      lo = min(lo, x); hi = max(hi, x)
    }
  }}
  print(hi < 0 ? 0 : hi - lo)
case "width":
  print(Int(CGDisplayBounds(CGMainDisplayID()).width))
default:
  fail("unknown command \(a[1])")
}
