import CoreGraphics
import CoreText
import Foundation
import ImageIO

// KITE. Draw all five artboards in screen coordinates. One edit affects only
// the two elements contained in copy3() and price5(). Each shot is 72 frames.
let w = 960, h = 540, fps = 24
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let bgra = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
func canvas(_ W:Int,_ H:Int) -> CGContext {
    let ctx=CGContext(data:nil,width:W,height:H,bitsPerComponent:8,bytesPerRow:W*4,space:cs,bitmapInfo:bgra)!
    ctx.translateBy(x:0,y:CGFloat(H));ctx.scaleBy(x:1,y:-1)
    ctx.interpolationQuality = .high
    return ctx
}
var g=canvas(w,h)
let dark=0x14141a, cream=0xfff5d7, yellow=0xffdd37, coral=0xff4b1c, sky=0x9cddff
typealias P = CGPoint
func c(_ rgb:Int,_ a:Double=1) -> CGColor {
    CGColor(srgbRed:Double(rgb >> 16)/255,green:Double((rgb >> 8)&255)/255,blue:Double(rgb&255)/255,alpha:a)
}
func keep(_ f:()->Void){g.saveGState();f();g.restoreGState()}
func at(_ x:Double,_ y:Double,_ a:Double=0,_ scale:Double=1,_ f:()->Void){
    guard scale>0.0001 else{return}
    keep {g.translateBy(x:x,y:y);g.rotate(by:a * .pi/180);g.scaleBy(x:scale,y:scale);f()}
}
func grad(_ a:P,_ b:P,_ cols:[Int]){
    let p=CGGradient(colorsSpace:cs,colors:cols.map{c($0)} as CFArray,locations:nil)!
    g.drawLinearGradient(p,start:a,end:b,options:[.drawsAfterEndLocation,.drawsBeforeStartLocation])
}
func circle(_ x:Double,_ y:Double,_ r:Double,_ col:Int,_ opacity:Double=1) {
    g.setFillColor(c(col,opacity));g.fillEllipse(in:CGRect(x:x-r,y:y-r,width:2*r,height:2*r))
}
func ring(_ x:Double,_ y:Double,_ r:Double,_ col:Int,_ s:Double=1,_ a:Double=1) {
    g.setStrokeColor(c(col,a));g.setLineWidth(s)
    g.strokeEllipse(in:CGRect(x:x-r,y:y-r,width:2*r,height:2*r))
}
func box(_ x:Double,_ y:Double,_ W:Double,_ H:Double,_ col:Int,_ radius:Double=0,_ a:Double=1){
    let q=CGRect(x:x,y:y,width:W,height:H)
    g.setFillColor(c(col,a));g.addPath(CGPath(roundedRect:q,cornerWidth:radius,cornerHeight:radius,transform:nil));g.fillPath()
}
func path(_ pts:[P],_ col:Int,_ opacity:Double=1){
    g.beginPath();g.addLines(between:pts);g.closePath()
    g.setFillColor(c(col,opacity));g.fillPath()
}
func pt(_ a:Double,_ r:Double)->P{P(x:r*cos(a),y:r*sin(a))}
func noise(_ i:Int)->Double{
    let k=sin(Double(i)*287.44+12.121)*9958.5453
    return k-floor(k)
}
func f(_ t:Double,_ delay:Double,_ dur:Double)->Double{max(0,min(1,(t-delay)/dur))}
func quick(_ x:Double)->Double{1-pow(1-x,4)}
func soft(_ x:Double)->Double{x*x*(3-2*x)}
func pop(_ x:Double)->Double{1+pow(x-1,2)*(2.31*(x-1)+1.31)}
func logo(_ str:String,_ x:Double,_ y:Double,_ width:Double,_ height:Double,_ color:Int,_ font:String="Impact",_ space:Double=0) {
    guard width>0 && height>0 else{return}
    let face=CTFontCreateWithName(font as CFString,100,nil)
    let a=[kCTFontAttributeName:face,kCTKernAttributeName:space,kCTForegroundColorAttributeName:c(color)] as CFDictionary
    let line=CTLineCreateWithAttributedString(CFAttributedStringCreate(nil,str as CFString,a))
    let bounds=CTLineGetBoundsWithOptions(line,[.useGlyphPathBounds])
    keep {
        g.translateBy(x:x,y:y+height)
        g.scaleBy(x:width/bounds.width,y:-height/bounds.height)
        g.textPosition=P(x:-bounds.origin.x,y:-bounds.origin.y);g.textMatrix = .identity
        CTLineDraw(line,g)
    }
}
func sparkle(_ x:Double,_ y:Double,_ r:Double,_ col:Int,_ ang:Double){
    at(x,y,ang,r){
        g.beginPath();g.move(to:P(x:0,y:-1))
        for i in 1...4{
            let a=Double(i)*Double.pi/2-Double.pi/2
            g.addQuadCurve(to:pt(a,1),control:pt(a-Double.pi/4,0.105))
        }
        g.setFillColor(c(col));g.fillPath()
    }
}
// Elliptical soft shadow on the receiving plane.
func pool(_ x:Double,_ y:Double,_ r:Double,_ col:Int,_ a:Double){
    at(x,y,0,r){
        g.scaleBy(x:1,y:0.132)
        let p=CGGradient(colorsSpace:cs,colors:[c(col,a),c(col,0)] as CFArray,locations:nil)!
        g.drawRadialGradient(p,startCenter:.zero,startRadius:0,endCenter:.zero,endRadius:1,options:[])
    }
}
func readCan()->CGImage?{
    let source=URL(fileURLWithPath:"../site/assets/kite.png")
    guard let s=CGImageSourceCreateWithURL(source as CFURL,nil) else{return nil}
    return CGImageSourceCreateImageAtIndex(s,0,[kCGImageSourceShouldCacheImmediately:true] as CFDictionary)
}
let bottle=readCan()
func can(_ x:Double,_ y:Double,_ height:Double,_ ang:Double,_ shadow:Double=0.20){
    at(x,y,ang){
        g.scaleBy(x:1,y:-1)
        if let img=bottle {
            let width=Double(img.width)*height/Double(img.height)
            g.setShadow(offset:CGSize(width:height*0.022,height:-height*0.029),blur:height*0.038,color:c(0x260b00,shadow))
            g.draw(img,in:CGRect(x:-width/2,y:-height/2,width:width,height:height))
        } else {
            box(-height*0.22,-height/2,height*0.44,height,coral,height*0.04)
        }
    }
}

// Original cut blood orange drawing. Ten irregular wedges, pith and juice vesicles.
func citrusImage()->CGImage {
    let saved=g
    g=canvas(900,900)
    defer{g=saved}
    at(450,450,0,4.5){
        circle(0,0,99,0xf3450d)
        ring(0,0,97,0xff9613,3)
        circle(0,0,94,0xffd766)
        circle(0,0,90,cream)
        for i in 0..<900{
            let v=pt(noise(i)*6.283,89+noise(i+90)*9)
            circle(v.x,v.y,0.19+noise(i+4)*0.77,cream,0.54)
        }
        var prev = -0.13
        for i in 0..<10{
            let next = Double(i+1)*Double.pi*0.2-0.13 + (i==9 ? 0:0.08*sin(Double(i)*8))
            keep {
                let start=prev+0.011, end=next-0.009
                g.move(to:pt((start+end)/2,5))
                g.addArc(center:.zero,radius:88,startAngle:start,endAngle:end,clockwise:false)
                g.closePath();g.clip()
                grad(pt(start,5),pt(end,99),[0xff7830,0xff4721,0xbd1428,0xff5e21])
                for j in 0..<135{
                    let n = i*195+j
                    let a=start+(end-start)*noise(n)
                    let v=pt(a,5+85*sqrt(noise(n+200)))
                    let long=2+8*noise(n+1)
                    at(v.x,v.y,a*180/Double.pi-19+38*noise(n+26)){
                        let k=[0xffffff,0xffb638,0xff822d,0x891027,0xff9918][j%5]
                        box(-long/2,-0.72,long,1.75,k,0.75,0.22+0.32*noise(n+9))
                    }
                }
            }
            prev=next
        }
        circle(0,0,5,cream)
    }
    return g.makeImage()!
}
let fruit=citrusImage()
func slice(_ x:Double,_ y:Double,_ r:Double,_ ang:Double,_ inclination:Double=0.94) {
    at(x,y,ang,r/100){
        g.scaleBy(x:1,y:inclination)
        circle(0,6,98,0xb82408)
        circle(0,3,99,0xff6a16)
        g.draw(fruit,in:CGRect(x:-100,y:-100,width:200,height:200))
    }
}
func bubbly(_ t:Double,_ n:Int,_ col:Int,_ v:Double=1){
    for i in 1...n{
        let x = 960*noise(i)+16*sin(t*3+Double(i))
        let y = 582-(598*noise(i+445)+t*(38+126*noise(i+876))*v).truncatingRemainder(dividingBy:620)
        let r = 1.5+6*pow(noise(i+7),3)
        ring(x,y,r,col,1.1,0.6)
        circle(x-r*0.34,y-r*0.36,r*0.28,col,0.87)
    }
}
func opener(_ t:Double){
    grad(.zero,P(x:960,y:540),[0xfff4be,0xffdb41,0xffb91a])
    let enter=quick(f(t,0,0.83)), reach=soft(f(t,2.38,0.63))
    let h=448+20*sin(t*1.8)
    at(480,267,-3+3*sin(t*1.1),0.99+reach*0.3){
        for (idx,s) in ["K","I","T","E"].enumerated(){
            let x=[-427.0,-218,102,268][idx],wd=[194.0,92,150,155][idx]
            let d=quick(f(t,Double(idx)*0.055-0.042,0.68))
            logo(s,x,(-168+(1-d)*(idx%2==0 ? 630 : -630)),wd,336,dark)
        }
    }
    slice(16+148*sin(t*0.49),-55+86*enter,71,-54+49*t,0.81)
    slice(921+23*cos(t*4),445+85*(1-enter),83,53-69*t,0.78)
    bubbly(t,14,cream)
    pool(490,504,184,0x64270a,0.36)
    can(481+83*(1-enter)-186*reach,272-11*sin(t*2.85),h+378*(1-enter)+156*reach,-10-28*(1-enter)+6*sin(t*2.48)+41*reach)
    sparkle(647-14*t,109+10*sin(3*t),23+13*cos(5*t),cream,10*t)
    sparkle(308,387,17+12*sin(5*t),cream,-5*t)
    let d=pow(f(t,2.49,0.51),2.4)
    if d>0 {slice(965-456*d,464-191*d,80+527*d,23+125*d)}
}
func citrus(_ t:Double) {
    grad(.zero,P(x:740,y:490),[0xd62a0d,0xff4916,0xf0340a])
    let a=quick(f(t,0,0.72)),z=pow(f(t,2.54,0.5),2)
    let speed=t*31+80*a
    at(52,87,-4+1.1*t){
        let u=quick(f(t,0.03,0.56))
        logo("BLOOD",-482*(1-u),0,390,145,cream)
        let v=quick(f(t,0.12,0.58))
        logo("ORANGE",-472*(1-v),157,401,149,yellow)
        let r=quick(f(t,0.31,0.48))
        if r>0.01 {logo("S P A R K L I N G",5,327,201*r,18,dark,"HelveticaNeue-Bold",1)}
    }
    bubbly(t,23,cream)
    slice(503+224*a+22*sin(t*1.77),268-21*cos(t*3),627-381*a+55*z,156+speed,0.928)
    let k=quick(f(t,0.23,0.7))
    can(696+331*(1-k)+245*z,262-66*(1-k)+11*cos(t*2),430+36*sin(t*0.87),14+20*(1-k)-8*sin(t*2.5)+35*z)
    sparkle(531,169,24+13*sin(4*t),cream,10*t)
    sparkle(867,404,31+13*sin(6*t),cream,-10*t)
    if z>0 {circle(475,535,819*z,0xffbe39)}
}
func sundown(_ t:Double){
    grad(.zero,P(x:0,y:332),[0xf54a32,0xff8645,0xffca34])
    let d=quick(f(t,0,0.65))
    let y=236+47*soft(t/3)
    circle(480,y,207+41*(1-d),0xffec83)
    circle(480,y,194+44*(1-d),0xfff8c9)
    for i in 0...5{
        let k=Double(i)
        box(0,252+k*16,960,1.6+k*1.1,0xffc142)
    }
    keep{
        g.clip(to:CGRect(x:0,y:333,width:960,height:207))
        grad(P(x:0,y:333),P(x:0,y:540),[0xff982b,0xff5217,0xa71a2e])
        for i in 1...92{
            let j=Double(i)
            let y=334+pow(noise(i+542),1.57)*194
            let r=1.4+(y-330)*0.023
            let x=480+cos(3*t+j)*24+(noise(i)-0.5)*((y-333)*2+240)
            box(x,y,13+noise(i+42)*58,r,cream,r*0.5,0.74)
        }
        for i in 1...38{
            let x=960*noise(i+480)+12*sin(3*t+Double(i))
            let y=329+noise(i+345)*209
            box(x,y,16+noise(i)*59,2,0x88181c,1,0.34)
        }
    }
    // Radiating sunset rays, graphic soda bubbles and point highlights.
    bubbly(t,30,cream,0.51)
    for i in 0..<15{
        let a=Double(i+1)*Double.pi/16
        at(480-267*cos(a),y-267*sin(a),-a*180/Double.pi){
            box(-22,-1,34+12*cos(t*3+Double(i)),2,cream,1,0.8)
        }
    }
    pool(480,408,214,0x63211a,0.36)
    let breath=sin(t*2.32)
    can(480-37*cos(t*1.6),218+7*breath+21*(1-d),360+16*d,-14+17*soft(t/3.0)+3*breath)
    sparkle(337,236,25+7*sin(t*5),cream,18*t)
    sparkle(618,187,16+9*cos(t*6),cream,16*t)
}
func copy3(_ frame:Int,_ price:String,_ alt:Bool){
    let a = frame < 34
    let words = a ? (alt ? "Cold. Crisp. Citrus." : "Made for golden hour.") : "A 12-pack for $"+price+"."
    let width:Double=a ? (alt ? 304:340) : 272
    box(480-width/2-24,435,width+48,66,dark,13)
    logo(words,480-width/2,451,width,33,0xffffff,"HelveticaNeue-Bold",-1.6)
}
func ice(_ x:Double,_ y:Double,_ a:Double,_ r:Double) {
    at(x,y,a,r/100){
        let sq=CGRect(x:-50,y:-50,width:100,height:100)
        let p=CGPath(roundedRect:sq,cornerWidth:16,cornerHeight:16,transform:nil)
        g.addPath(p);g.clip()
        box(-50,-50,100,100,0xbcecff,0,0.68)
        for i in 0...3{
            at(0,0,Double(i)*90){
                path([P(x:-50,y:-50),P(x:50,y:-50),P(x:33,y:-35),P(x:-35,y:-29)],i%2==0 ? 0xffffff:0x489be1,0.65)
            }
        }
        box(-38,-40,70,76,0xf4ffff,11,0.4)
        box(-49,-43,4,70,0xffffff,2,0.88)
        box(-42,-48,63,4,0xffffff,2,0.77)
        box(-37,-38,41,8,0xffffff,4,0.78)
        box(27,-23,6,41,0x599dd5,3,0.46)
        for i in 1...8 {circle(noise(i)*50-25,noise(i+354)*50-25,1+noise(i+100)*4,0xffffff,0.55)}
    }
}
func chill(_ t:Double){
    grad(.zero,P(x:870,y:495),[0x388ee5,0x9bdfff,0xe1fcff])
    let a=quick(f(t,0,0.72)),z=soft(f(t,2.55,0.5))
    bubbly(t,48,0xffffff)
    let fall=Double(1-a)*440
    at(511,111,3.3-0.9*t){
        logo("ICE",8+432*(1-a),-34,268,172,dark)
        logo("COLD",9+447*(1-quick(f(t,0.07,0.66))),149,364,176,dark)
    }
    ice(48+54*sin(t*1.7),141+22*cos(t*3)-fall,-22+59*t,150)
    ice(440-27*cos(t*2),78-fall+23*sin(t*2),-3-42*t,83)
    ice(866+22*cos(t*3),111+34*sin(t*4)-fall,-26+31*t,88)
    let fly = 1-quick(f(t,-0.05,0.68))
    can(272+154*fly+24*sin(t*2.3),273-51*fly+555*z+21*cos(t*2),562+241*fly-32*a,15+15*fly-10*sin(t*2.5)+11*z)
    ice(426+71*sin(2*t+2),444+29*sin(t*3.5)-fall+225*z,41+58*t,145)
    ice(63+36*cos(2*t),397+43*sin(t*3)+fall,-23-34*t,113)
    sparkle(344,170,27+14*sin(5*t),cream,-11*t)
    sparkle(844,428,22+11*cos(5*t),cream,12*t)
    if z>0{ at(480,865-686*z,-10){box(-630,-268,1260,650,dark)} }
}
func offer(_ t:Double){
    grad(.zero,P(x:944,y:395),[0x15151a,0x23232b,0x121215])
    let a=quick(f(t,0,0.62))
    at(690,260,7*t,0.48+a*0.52){
        var pts:[P]=[]
        for j in 0..<40{pts.append(pt(Double(j)*Double.pi/20, j%2==0 ? 275:208))}
        path(pts,yellow)
    }
    let b=pop(f(t,-0.13,0.78)),L=pop(f(t,0.08,0.63)),R=pop(f(t,0.16,0.69))
    pool(675,490,215,0x000000,0.65)
    can(670-136*L,269+297*(1-L)+7*cos(2.4*t),336,-4-17*L-3*sin(t*2.1))
    can(687+123*R,246+299*(1-R)+9*sin(t*2.7),338,8+10*R+5*sin(t*1.9))
    can(674+8*cos(t*2),256+602*(1-b)-11*sin(t*2.3),428,-5+3*cos(t*2.4),0.45)
    sparkle(516,93,26+12*cos(t*4.3),cream,9*t)
    sparkle(862,431,33+11*sin(t*4),cream,-8*t)
    logo("KITE",65,58,88,35,coral,"Arial-Black",-7)
    logo("BLOOD ORANGE",175,75,184,16,cream,"HelveticaNeue-Bold",6)
    box(64,415,291,52,cream,26)
    logo("12-PACK",121,429,177,24,dark,"HelveticaNeue-Bold",8)
}
func price5(_ t:Double,_ price:String){
    let b=pop(f(t,-0.18,0.69))
    at(211,272,0,b){
        logo("$",-150,-104,62,99,yellow)
        logo(price,-81,-128,237,236,cream,"Impact",-2.8)
    }
}
func frame(_ shot:Int,_ i:Int,_ offerPrice:String,_ alternate:Bool){
    let t=Double(i)/Double(fps)
    switch shot{
    case 1:opener(t)
    case 2:citrus(t)
    case 3:sundown(t);copy3(i,offerPrice,alternate)
    case 4:chill(t)
    case 5:offer(t);price5(t,offerPrice)
    default:fatalError("Unknown shot")
    }
}
let bytes=Data(bytesNoCopy:g.data!,count:w*h*4,deallocator:.none)
let args=CommandLine.arguments
guard args.count>=2 else{fatalError("Pass a shot ID")}
for id in args.dropFirst(){
    let bits=id.split(separator:":")
    let shot=Int(String(bits[0].first!))!
    let frames=bits.count==1 ? Array(0..<72) : bits.dropFirst().map{Int($0)!}
    for i in frames {
        autoreleasepool{
            frame(shot,i,bits[0].contains("24") ? "24":"29",bits[0].hasSuffix("b"))
            FileHandle.standardOutput.write(bytes)
        }
    }
}
