import Foundation
import CoreGraphics
import ImageIO
import CoreText

let w=616,h=1400
let cs=CGColorSpace(name:CGColorSpace.sRGB)!
let c=CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:4*w,space:cs,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
c.translateBy(x:0,y:CGFloat(h)); c.scaleBy(x:1,y:-1)
func color(_ rgb:Int,_ a:Double=1)->CGColor { CGColor(srgbRed:Double(rgb>>16)/255,green:Double((rgb>>8)&255)/255,blue:Double(rgb&255)/255,alpha:a) }
func save(_ fn:()->Void) { c.saveGState(); fn(); c.restoreGState() }
func box(_ x:Double,_ y:Double,_ width:Double,_ height:Double,_ k:Int,_ a:Double=1){ c.setFillColor(color(k,a));c.fill(CGRect(x:x,y:y,width:width,height:height)) }
func disk(_ x:Double,_ y:Double,_ r:Double,_ k:Int,_ a:Double=1){ c.setFillColor(color(k,a));c.fillEllipse(in:CGRect(x:x-r,y:y-r,width:r*2,height:r*2)) }
func polygon(_ pts:[(Double,Double)],_ col:Int) { c.setFillColor(color(col));c.beginPath();for (i,p) in pts.enumerated(){if i==0{c.move(to:.init(x:p.0,y:p.1))}else{c.addLine(to:.init(x:p.0,y:p.1))}}; c.closePath();c.fillPath() }
func grad(_ stops:[(Double,Int,Double)], _ x:Double,_ y:Double,_ x2:Double,_ y2:Double){
 let g=CGGradient(colorsSpace:cs,colors:stops.map{color($0.1,$0.2)} as CFArray,locations:stops.map{CGFloat($0.0)})!; c.drawLinearGradient(g,start:.init(x:x,y:y),end:.init(x:x2,y:y2),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
}
func printAt(_ t:String,_ x:Double,_ y:Double,_ width:Double,_ height:Double,_ col:Int,_ font:String="HelveticaNeue-Bold",_ kerning:Double=1,_ lean:Double=0) {
 let f=CTFontCreateWithName(font as CFString,100,nil)
 let line=CTLineCreateWithAttributedString(CFAttributedStringCreate(nil,t as CFString,[kCTFontAttributeName:f,kCTForegroundColorAttributeName:color(col),kCTKernAttributeName:kerning] as CFDictionary))
 let b=CTLineGetBoundsWithOptions(line,[.useGlyphPathBounds])
 save{c.translateBy(x:x-width/2,y:y+height);c.concatenate(CGAffineTransform(a:1,b:0,c:lean,d:1,tx:0,ty:0));c.scaleBy(x:width/b.width,y:-height/b.height);c.textPosition=CGPoint(x:-b.minX,y:-b.minY);c.textMatrix = .identity; CTLineDraw(line,c)}
}
func chrome(_ x:Double,_ y:Double,_ width:Double,_ height:Double){
 save{let cg=CGPath(roundedRect:CGRect(x:x,y:y,width:width,height:height),cornerWidth:height*0.46,cornerHeight:height*0.47,transform:nil);c.addPath(cg);c.clip()
 grad([(0,0x33343c,1),(0.03,0xcecaba,1),(0.08,0x78736f,1),(0.15,0xffffff,1),(0.24,0xececef,1),(0.38,0x83858b,1),(0.45,0xdedacb,1),(0.62,0xf6f5eb,1),(0.72,0x67676a,1),(0.79,0x33343a,1),(0.87,0xb5b5ad,1),(0.92,0xfefefe,1),(0.96,0x5f6268,1),(1,0xe5e2da,1)],x,0,x+width,0)
 grad([(0,0x070817,0.6),(0.11,0xffffff,0.22),(0.24,0xffffff,0.85),(0.38,0x01010a,0.32),(0.63,0xffffff,0.18),(0.82,0x040312,0.58),(0.91,0xffffff,0.68),(1,0x131219,0.8)],0,y,0,y+height)}
}
let bone=0xfff1ca,ink=0x170f17,tang=0xff5015,yolk=0xffc935
chrome(52,1350,512,45)
save{
 c.beginPath(); c.move(to:.init(x:43,y:24)); c.addLine(to:.init(x:573,y:24)); c.addCurve(to:.init(x:609,y:148),control1:.init(x:563,y:69),control2:.init(x:609,y:90)); c.addLine(to:.init(x:609,y:1286));c.addCurve(to:.init(x:564,y:1372),control1:.init(x:609,y:1340),control2:.init(x:577,y:1344));c.addLine(to:.init(x:52,y:1372)); c.addCurve(to:.init(x:7,y:1286),control1:.init(x:39,y:1344),control2:.init(x:7,y:1340));c.addLine(to:.init(x:7,y:148));c.addCurve(to:.init(x:43,y:24),control1:.init(x:7,y:90),control2:.init(x:53,y:69)); c.closePath(); c.clip()
 grad([(0,0xd72b0d,1),(0.14,0xff5214,1),(0.46,0xff5613,1),(0.72,0xff4c14,1),(1,0xdf270c,1)],0,0,0,1390)
 printAt("S P A R K L I N G",308,164,255,27,ink)
 printAt("KITE",292,238,496,272,bone,"HelveticaNeue-CondensedBlack",-4,-0.14)
 printAt("KITE",280,222,496,272,ink,"HelveticaNeue-CondensedBlack",-4,-0.14)
 printAt("BLOOD ORANGE",308,565,372,40,ink,"HelveticaNeue-Bold",5)
 disk(306,898,226,bone)
 disk(306,898,210,yolk)
 for i in 0..<9 {
  let x=Double(i)*2*Double.pi/9.0+0.07
  c.beginPath();c.move(to:.init(x:306,y:898));c.addArc(center:.init(x:306,y:898),radius:194,startAngle:x,endAngle:x+0.67,clockwise:false);c.closePath();c.setFillColor(color(i%2==0 ? 0xf94418:0xff5f15));c.fillPath()
 }
 for j in 0..<5 {
  let y=Double(888+49*j)
  polygon([(-20,y+85),(640,y-126),(640,y-108),(-20,y+126)],ink)
 }
 polygon([(256,900),(443,698),(403,857),(259,930)],ink)
 polygon([(253,898),(444,692),(325,917),(248,960)],bone)
 polygon([(253,898),(444,692),(290,913)],ink)
 printAt("SODA   /   330 ML",308,1210,254,28,bone,"HelveticaNeue-Bold",6)
 grad([(0,0x330704,0.84),(0.035,0x761800,0.19),(0.10,0x470b01,0.25),(0.22,0xffeeaa,0.04),(0.4,0xffa10a,0),(0.62,0x1b0303,0),(0.83,0x2b0800,0.37),(0.89,0x140104,0.51),(0.97,0x52170d,0.11),(1,0x2d0400,0.76)],5,0,611,0)
 grad([(0,0xffffff,0.02),(0.078,0xffffff,0.19),(0.10,0xffecad,0.02),(0.147,0xffefdf,0.04),(0.22,0xfffae6,0.28),(0.26,0xffffff,0.16),(0.38,0xffead4,0.02),(0.7,0xfff8de,0.01),(0.90,0xfff9f9,0),(0.948,0xffd7cb,0.31),(0.98,0xffba92,0.14),(1,0xffffff,0.22)],0,0,616,0)
 grad([(0,0x130904,0.9),(0.022,0x200000,0.6),(0.032,0x220400,0.26),(0.053,0xffe695,0.28),(0.089,0xffeec1,0.18),(0.112,0xffffff,0.02),(0.938,0x1a0500,0),(0.956,0x330d03,0.24),(0.971,0xf9f2d7,0.2),(0.985,0x1d0907,0.5),(1,0x17060b,0.6)],0,20,0,1373)
 var seed:UInt64=741
 func rand()->Double {seed=seed &* 6364136223846793005 &+ 1; return Double(seed>>32)/4294967296}
 for _ in 0..<710 {
   let x=rand()*606+6, y=rand()*1220+90,r=pow(rand(),4.2)*8+0.76
   if x>130 && x<500 && rand()<0.67 {continue}
   save{c.translateBy(x:x,y:y); c.scaleBy(x:0.6+0.4*sin(x/616*Double.pi),y:1+rand()*0.3)
     disk(0.1*r,0.3*r,r*1.12,0x2c0901,0.19)
     disk(0,0,r,0x641c00,0.14)
     disk(-0.18*r,-0.3*r,r*0.75,0x07020a,0.17)
     disk(0.21*r,0.49*r,r*0.41,0xffeda3,0.48)
     disk(-0.4*r,-0.57*r,r*0.22,0xffffff,0.94)
     disk(-0.04*r,-0.69*r,r*0.12,0xffffff,0.67)
   }
 }
}
chrome(31,6,554,33)
let file=URL(fileURLWithPath:"site/assets/kite.png")
let dest=CGImageDestinationCreateWithURL(file as CFURL,"public.png" as CFString,1,nil)!
CGImageDestinationAddImage(dest,c.makeImage()!,nil)
precondition(CGImageDestinationFinalize(dest))
