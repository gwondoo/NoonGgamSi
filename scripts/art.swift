import AppKit

func render(_ path: String, _ width: Int, _ height: Int, _ scale: Int, draw: () -> Void) throws {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width*scale, pixelsHigh: height*scale,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let t = NSAffineTransform()
    t.scale(by: CGFloat(scale))
    t.concat()
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
}

let ink = NSColor(srgbRed: 0.06, green: 0.21, blue: 0.25, alpha: 1)
let teal = NSColor(srgbRed: 0.02, green: 0.47, blue: 0.43, alpha: 1)
let mint = NSColor(srgbRed: 0.78, green: 0.97, blue: 0.89, alpha: 1)
func label(_ s: String, _ y: CGFloat, _ size: CGFloat, _ weight: NSFont.Weight, _ color: NSColor) {
    let a: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color]
    s.draw(at: NSPoint(x: 330-s.size(withAttributes:a).width/2, y:y), withAttributes:a)
}
for scale in [1,2] {
    try render(".build/install" + (scale == 2 ? "@2x" : "") + ".png",660,408,scale) {
        NSGradient(starting: mint, ending: .white)!.draw(in: NSMakeRect(0,0,660,408),angle: -90)
        label("눈깜쉬",342,32,.bold,ink)
        label("20분마다, 20초만.   ·   A little rest for your eyes.",312,15,.medium,teal)
        let arrow = NSBezierPath()
        arrow.move(to:NSPoint(x:283,y:208))
        arrow.line(to:NSPoint(x:377,y:208))
        arrow.move(to:NSPoint(x:357,y:228))
        arrow.line(to:NSPoint(x:377,y:208))
        arrow.line(to:NSPoint(x:357,y:188))
        arrow.lineWidth = 7
        arrow.lineJoinStyle = .round
        arrow.lineCapStyle = .round
        teal.setStroke()
        arrow.stroke()
        label("눈깜쉬를 오른쪽 응용 프로그램 폴더로 드래그하세요",60,18,.semibold,ink)
        label("Drag NoonGgamSwi into Applications",34,15,.medium,teal)
    }
    for size in [16,32,128,256,512] {
        let suffix = scale == 2 ? "@2x" : ""
        try render(".build/Eye.iconset/icon_\(size)x\(size)\(suffix).png",size,size,scale) {
            let t = NSAffineTransform()
            t.scale(by:CGFloat(size)/100)
            t.concat()
            let tile = NSBezierPath(roundedRect:NSMakeRect(5,5,90,90),xRadius:22,yRadius:22)
            NSGradient(starting:teal,ending:ink)!.draw(in:tile,angle:-90)
            mint.setStroke()
            for x in [20,56] {
                let eye = NSBezierPath()
                eye.move(to:NSPoint(x:x,y:53))
                eye.relativeCurve(to:NSPoint(x:24,y:0),controlPoint1:NSPoint(x:5,y:-15),controlPoint2:NSPoint(x:19,y:-15))
                eye.lineWidth = 6
                eye.lineCapStyle = .round
                eye.stroke()
            }
        }
    }
}
