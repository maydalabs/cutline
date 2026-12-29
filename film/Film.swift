import Foundation
import CoreGraphics
import CoreText
import ImageIO

// Cutline — original motion design, 25 s at 30 fps. Top-left artboard.
// All geometry is drawn at output resolution, one frame in memory at a time.
let W = 1920, H = 1080, frames = 750, fps = 30
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let format = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
let g = CGContext(data:nil,width:W,height:H,bitsPerComponent:8,bytesPerRow:4*W,space:space,bitmapInfo:format)!
g.translateBy(x:0,y:1080); g.scaleBy(x:1,y:-1); g.interpolationQuality = .high
let ink=0x0d1014, paper=0xfff8ea, red=0xff653f, mint=0xb8e4a3, muted=0xb6bab9, rust=0x9b240d
let bold="HelveticaNeue-Bold", plain="HelveticaNeue-Medium", mono="Menlo-Bold", black="HelveticaNeue-CondensedBlack"
typealias P=CGPoint
let assetURL=URL(fileURLWithPath:ProcessInfo.processInfo.environment["KITE_ASSET"] ?? "../site/assets/kite.png")
func loadCan()->CGImage? {
    guard let src=CGImageSourceCreateWithURL(assetURL as CFURL,nil) else {return nil}
    return CGImageSourceCreateImageAtIndex(src,0,[kCGImageSourceShouldCacheImmediately:true] as CFDictionary)
}
let can=loadCan()
let base=Data(bytesNoCopy:g.data!,count:4*W*H,deallocator:.none)
let diam = Double.pi * 2
func p(_ x:Double,_ y:Double)->P { P(x:x,y:y) }
func range(_ t:Double,_ start:Double,_ duration:Double)->Double { min(1,max(0,(t-start)/duration)) }
func lerp(_ a:Double,_ b:Double,_ u:Double)->Double { a+(b-a)*u }
func smooth(_ t:Double,_ start:Double,_ d:Double)->Double {
    let x=range(t,start,d)
    return x*x*x*(x*(x*6-15)+10)
}
func pop(_ t:Double,_ start:Double,_ d:Double=0.5)->Double {
    1-pow(1-range(t,start,d),4)
}
func hex(_ c:Int,_ a:Double=1)->CGColor { CGColor(srgbRed:Double(c>>16)/255,green:Double((c>>8)&255)/255,blue:Double(c&255)/255,alpha:a) }
func wrap(_ draw:()->Void) { g.saveGState(); draw(); g.restoreGState() }
func stage(_ x:Double,_ y:Double,_ degrees:Double=0,_ scale:Double=1,_ draw:()->Void) {
    if scale<0.0001 {return}
    wrap{g.translateBy(x:x,y:y);g.rotate(by:degrees * .pi / 180);g.scaleBy(x:scale,y:scale);draw()}
}
var opacity:Double=1
func fade(_ a:Double,_ draw:()->Void) {
    if a<=0.0001 {return}
    let parent=opacity;opacity=parent*min(1,a)
    wrap{g.setAlpha(opacity);draw()}
    opacity=parent
}
func rise(_ t:Double,_ start:Double,_ draw:()->Void) {
    let h=pop(t,start)
    fade(h) {stage(0,55*(1-h)){draw()}}
}
func clip(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ r:Double=0) {
    let b=CGRect(x:x,y:y,width:w,height:h)
    g.addPath(CGPath(roundedRect:b,cornerWidth:r,cornerHeight:r,transform:nil));g.clip()
}
func box(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ c:Int,_ r:Double=0,_ alpha:Double=1) {
    if w<=0 || h<=0 {return}
    let b=CGRect(x:x,y:y,width:w,height:h);g.setFillColor(hex(c,alpha))
    if r<0.01 {g.fill(b)}
    else {g.addPath(CGPath(roundedRect:b,cornerWidth:r,cornerHeight:r,transform:nil));g.fillPath()}
}
func poly(_ pts:[P],_ c:Int,_ a:Double=1) {
    g.beginPath();g.addLines(between:pts);g.closePath();g.setFillColor(hex(c,a));g.fillPath()
}
func line(_ x:Double,_ y:Double,_ u:Double,_ v:Double,_ c:Int,_ w:Double=3,_ alpha:Double=1) {
    g.beginPath();g.move(to:p(x,y));g.addLine(to:p(u,v));g.setLineWidth(w);g.setStrokeColor(hex(c,alpha));g.strokePath()
}
func dot(_ x:Double,_ y:Double,_ r:Double,_ c:Int,_ a:Double=1) {
    if r<=0 {return}
    g.setFillColor(hex(c,a));g.fillEllipse(in:CGRect(x:x-r,y:y-r,width:2*r,height:2*r))
}
func ring(_ x:Double,_ y:Double,_ r:Double,_ c:Int,_ w:Double=2,_ a:Double=1) {
    g.setStrokeColor(hex(c,a));g.setLineWidth(w);g.strokeEllipse(in:CGRect(x:x-r,y:y-r,width:2*r,height:2*r))
}
func gradient(_ a:P,_ b:P,_ colors:[Int]) {
    let gr=CGGradient(colorsSpace:space,colors:colors.map{hex($0)} as CFArray,locations:nil)!
    g.drawLinearGradient(gr,start:a,end:b,options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
}
func bloom(_ x:Double,_ y:Double,_ radius:Double,_ color:Int,_ opacity:Double) {
    let grad=CGGradient(colorsSpace:space,colors:[hex(color,opacity),hex(color,opacity*0.50),hex(color,0)] as CFArray,locations:[0,0.48,1])!
    g.drawRadialGradient(grad,startCenter:p(x,y),startRadius:0,endCenter:p(x,y),endRadius:radius,options:[])
}
func type(_ s:String,_ x:Double,_ y:Double,_ sz:Double,_ c:Int=paper,_ kern:Double = -0.055,_ font:String=bold,_ anchor:Double=0,_ maxW:Double=1910) {
    let face=CTFontCreateWithName(font as CFString,sz,nil)
    let attrs=[kCTFontAttributeName:face,kCTKernAttributeName:sz*kern,kCTForegroundColorAttributeName:hex(c)] as CFDictionary
    let l=CTLineCreateWithAttributedString(CFAttributedStringCreate(nil,s as CFString,attrs))
    let width=CTLineGetTypographicBounds(l,nil,nil,nil), ratio=min(1,maxW/max(1,width))
    wrap{g.translateBy(x:x-anchor*width*ratio,y:y);g.scaleBy(x:ratio,y:-1);g.textMatrix = .identity;g.textPosition = .zero;CTLineDraw(l,g)}
}
func label(_ txt:String,_ x:Double,_ y:Double,_ c:Int=muted,_ size:Double=28,_ anchor:Double=0) {
    type(txt,x,y,size,c,0.045,mono,anchor)
}
func logo(_ x:Double,_ y:Double,_ s:Double=1,_ c:Int=paper,_ symbol:Int=red){
    stage(x,y,0,s){
        for i in 0...2 {
            let a=Double(i), h=50-15*a,l=20*a+20
            poly([p(l,0),p(l+14,0),p(l+14-0.4*h,h),p(l-0.4*h,h)],symbol)
        }
        type("Cutline",84,43,53,c)
    }
}
func arrow(_ x:Double,_ y:Double,_ len:Double,_ c:Int,_ w:Double=12){
    if len<1 {return}
    let side=min(3.4*w,len*0.44)
    g.beginPath();g.move(to:p(x,y));g.addLine(to:p(x+len-w*0.5,y))
    g.move(to:p(x+len-side,y-side));g.addLine(to:p(x+len,y));g.addLine(to:p(x+len-side,y+side))
    g.setLineWidth(w);g.setStrokeColor(hex(c));g.strokePath()
}
func check(_ x:Double,_ y:Double,_ r:Double,_ c:Int) {
    wrap{g.setLineCap(.round);g.setLineJoin(.round);g.setLineWidth(r*0.28);g.setStrokeColor(hex(c))
        g.move(to:p(x-r*0.84,y));g.addLine(to:p(x-r*0.2,y+r*0.56));g.addLine(to:p(x+r*0.82,y-r*0.57));g.strokePath()}
}
func star(_ x:Double,_ y:Double,_ r:Double,_ angle:Double,_ c:Int) {
    stage(x,y,angle,r/100){
        var pts=[P]()
        for i in 0..<8 { let f=Double(i)*diam/8,d=Double(i%2==0 ? 100 : 17);pts.append(p(d*cos(f),d*sin(f))) }
        poly(pts,c)
    }
}
func product(_ x:Double,_ y:Double,_ height:Double,_ angle:Double,_ shadow:Bool=true) {
    stage(x,y,angle){
        if shadow {g.setShadow(offset:CGSize(width:height*0.022,height:-height*0.032),blur:height*0.04,color:hex(ink,0.45))}
        if let img=can {
            let w=height*Double(img.width)/Double(img.height)
            g.scaleBy(x:1,y:-1);g.draw(img,in:CGRect(x:-w/2,y:-height/2,width:w,height:height))
        } else {
            let k=height/1000
            stage(0,0,0,k){
                box(-215,-495,430,990,red,55); type("KITE",0,0,165,ink,-0.08,black,0.5)
            }
        }
    }
}
func wheel(_ x:Double,_ y:Double,_ r:Double,_ angle:Double,_ light:Bool=false) {
    stage(x,y,angle,r/260){
        dot(0,0,260,light ? paper : 0xff9158)
        dot(0,0,247,light ? 0xfdc57a : 0xffbd79)
        for i in 0..<11 {
            let a=Double(i)*diam/11
            let tone=[0xff502b,0xff6a37,0xee482b,0xff7940][i%4]
            g.move(to:p(cos(a+0.28)*10,sin(a+0.28)*10))
            g.addArc(center:p(0,0),radius:234,startAngle:a+0.013,endAngle:a+diam/11-0.013,clockwise:false)
            g.closePath();g.setFillColor(hex(tone));g.fillPath()
            for j in 0...5{
                let b=a+Double(j)*0.076+0.089,d=Double((i*71+j*29)%92)+72
                line(cos(b)*d,sin(b)*d,cos(b)*(d+46),sin(b)*(d+46),paper,3,0.19)
            }
        }
        dot(0,0,17,paper)
    }
}
func frameLabel(_ heading:String,_ index:String){
    logo(90,69,0.88)
    label(heading,960,103,paper,26,0.5)
    label(index,1830,103,muted,26,1)
}
func orbit(_ time:Double,_ x:Double,_ y:Double,_ r:Double,_ c:Int) {
    for i in 0..<3 {
        let rad=r+Double(i)*44
        ring(x,y,rad,c,1.5,0.24)
        let t=(i==1 ? -0.29 : 0.3)*time+1.9*Double(i)
        dot(x+rad*cos(t),y+rad*sin(t),7,c,0.76)
    }
}
func fizz(_ t:Double,_ x:Double,_ width:Double,_ height:Double,_ count:Int,_ c:Int){
    for n in 1...count {
        let i=Double(n), speed=0.075+Double(n%7)*0.015
        let fraction=(t*speed+Double(n*61%109)/109).truncatingRemainder(dividingBy:1)
        let px=x+Double(n*47%97)*width/97+sin(2*t+i*13)*13
        let py=height*(1-fraction), a=sin(fraction * .pi)
        if n%3==0 {dot(px,py,Double(n%5)+3,c,a*0.5)}
        else {ring(px,py,Double(n%13)+3,c,2,a*0.55)}
    }
}
func hero(_ t:Double,_ closing:Bool=false){
    box(0,0,1920,1080,ink)
    let flash=1-pop(t,0,0.84), factor=min(1,t/3.3)
    let x=1410-260*flash, y=535+sin(t*1.8)*12
    let zoom=1.0+flash*1.45+factor*0.04
    bloom(x-38,y+30,790,closing ? 0x694223 : 0xa2451c,0.62)
    stage(x,y,0,zoom){
        orbit(t,0,0,394,closing ? mint : paper)
        for i in 0..<68{
            let d=Double(i)
            stage(0,0,d*360/68+t*7){line(0,444,0,i%4==0 ? 469 : 456,paper,2,0.41)}
        }
        dot(0,0,372,closing ? mint : 0xffbc5b)
        wheel(0,0,352,-22-10*t,closing)
    }
    fizz(t,975,940,1080,47,paper)
    stage(x,y,0,zoom){
        product(0,0,902,16+sin(t*1.3)*3-26*flash)
        star(-323,-257,49+sin(t*3)*12,t*14,paper)
        star(294,146,34+cos(t*3)*12,t*21,paper)
        star(-120,368,24+sin(t*4)*5,t*11,paper)
    }
    logo(93,79)
    if closing {
        rise(t,0.02){label("KITE   /   12-PACK   /   FINAL",94,304,mint,32)}
        rise(t,0.08){type("Try the",83,516,210)}
        rise(t,0.19){type("edit.",82,744,281,red)}
        rise(t,0.37){
            dot(695,656,92,red);arrow(647,656,92,ink,13)
            type("Mehmet Emin Mayda",94,923,44)
            label("MAYDALABS",95,979,muted,28)
        }
        rise(t,0.48){stage(0,0,-2){box(1050,775,256,130,ink,66); type("$24",1175,876,100,mint,-0.05,bold,0.5)}}
    } else {
        rise(t,0.04){label("KITE   /   BLOOD ORANGE   /   12-PACK",96,274,0xf4caaf,29)}
        rise(t,0.06){type("One line",84,474,208,paper,-0.065,bold,0,877)}
        rise(t,0.20){type("changed.",82,665,208,paper,-0.065,bold,0,886)}
        rise(t,0.40){type("$29",89,934,205,paper,-0.06,bold)}
        let q=pop(t,0.93,0.47)
        if q>0 {line(94,892,94+349*q,892-67*q,red,15*q)}
        arrow(474,868,114*pop(t,1.11,0.44),red,14)
        let k=pop(t,1.34,0.53)
        stage(793,864,0,k){type("$24",0,70,205,red,-0.06,bold,0.5)}
    }
}
let names=["Opening","Citrus","Voice","Chill","Offer"]
let slot=352.0
func scene(_ i:Int,_ t:Double,_ scale:Double=1,_ signed:Bool=false,_ old:Bool=false) {
    stage(0,0,0,scale){
        clip(0,0,328,204,16)
        switch i {
        case 0:
            gradient(p(0,0),p(328,185),[0xff7441,0xffb25d])
            for k in 0...4 {ring(162,115,Double(k)*36+36+sin(t)*8,paper,1.4,0.56)}
            type("KITE",161,159,159,paper,-0.057,black,0.5,304)
            product(164,110,287,18+6*sin(t))
        case 1:
            box(0,0,328,204,paper)
            wheel(63,45,139,t*9)
            wheel(281,188,141,-t*14)
            star(232,33,19,t*23,ink)
            star(102,175,27,t*21,ink)
        case 2:
            gradient(p(0,0),p(324,129),[0x5d1e19,0xcd4727])
            fizz(t,0,328,204,24,paper)
            product(110,151,373,28+5*cos(t))
            product(261,108,339,-24+4*sin(t))
            if signed {
                box(34,142,260,47,ink,4)
                type(old ? "A 12-pack for $29." : "A 12-pack for $24.",164,177,31,paper,-0.04,bold,0.5,231)
            }
        case 3:
            gradient(p(50,0),p(300,212),[0x86b8c6,0xc4f2e9])
            for k in 0...8 {
                let f=Double(k)
                stage(35+f*35,99+86*cos(f*2.45+t*0.53),27+f*54+t*8){
                    box(-25,-25,50,50,paper,11,0.44)
                    box(-17,-19,36,34,0xb7ebf1,8,0.72)
                }
            }
            product(160,69,365,-49+5*sin(t*0.75))
            fizz(t,0,328,204,18,paper)
        default:
            gradient(p(50,110),p(305,110),[0xffae52,0xff6435])
            dot(97,105,102,0xffdb8b)
            product(94,105,174,9+4*cos(t))
            if signed {
                type(old ? "$29" : "$24",231,119,94,ink,-0.063,bold,0.5,162)
                label("12-PACK",236,157,ink,18,0.5)
            } else {star(229,101,44,15+t*9,paper);star(284,43,19,t*5,paper)}
        }
    }
}
func rowTrack(_ n:Int,_ y:Double,_ title:String,_ t:Double,_ start:Double) {
    let reveal=pop(t,start,0.46), change=smooth(t,start+0.52,0.34)
    let c=n==4 ? 0xffb783 : red
    let rx=Double(n)*slot+90, dest=rx+164
    let isVO=title=="Voiceover", cc=title=="Captions"
    let top=y+38
    let origin=isVO || cc ? 487.0 : 1290
    fade(reveal){
        stage(0,(1-reveal)*34){
            if isVO {
                for j in 0..<9 {
                    let h=23+26*abs(sin(Double(j)*2.26+t*2.6))
                    box(102+Double(j)*6,top-h*0.5,4.3,h,paper,2)
                }
            } else if cc {
                box(98,top-18,63,38,paper,7)
                type("CC",129,top+11,27,ink,-0.03,bold,0.5)
            } else {
                box(104,top-24,50,47,paper,7)
                type("$",129,top+13,37,ink,0,bold,0.5)
            }
            type(title,184,top+16,47,paper,-0.034,bold)
            line(493,top,dest,top,0x34383a,3)
            dot(492,top,5,c)
            if n==4 {line(493,top,origin+60,top,c,2,0.42)}
            box(rx,y,328,76,c,9,change>0 ? 1 : 0.24)
            if isVO {
                for k in 0..<54 {
                    let x=Double(k), h=7+abs(sin(1.51*x+t*0.87)*sin(0.26*x+t*1.12))*49
                    box(rx+13+x*5.5,top-h/2,3.8,h,change>0 ? ink : red,1.5)
                }
            } else {
                type(cc ? "A 12-pack for $24." : "$24",dest,top+16,cc ? 41:50,change>0 ? ink : c,-0.035,bold,0.5,288)
            }
            let u=pop(t,start+0.03,0.49)
            if u<1 && u>0{dot(lerp(494,rx,u),top,8,c)}
        }
    }
}
func timeline(_ t:Double){
    box(0,0,1920,1080,ink)
    let td=t-3.33
    let pack=smooth(t,5.78,0.67), last=smooth(t,11.15,0.47)
    let y=lerp(469,314,pack)+last*99
    let labelTime=["00:00","00:03","00:06","00:09","00:12","00:15"]
    var heading="KITE    /    15-SECOND AD"
    if t>=6.0 {heading="KITE    /    SOURCE TIMELINE"}
    if t>=11.38 {heading="KITE    /    OUTPUT"}
    frameLabel(heading,"5 CLIPS")
    if t<6.02 {
        let leave=smooth(t,5.73,0.29)
        fade(1-leave){
            g.translateBy(x:0,y:-100*leave)
            rise(td,-0.04){type("Why render the whole ad again?",85,323,117,paper,-0.054,bold,0,1740)}
            let u=pop(td,0.31,0.95)
            line(96,359,97+1700*u,359,red,6)
        }
    }
    if t>=6.02 && t<11.36 {
        let leave=smooth(t,11.09,0.27)
        rise(t,6.02){fade(1-leave){
            g.translateBy(x:0,y:-78*leave)
            type("Keep the footage.",85,245,102,mint,-0.056,bold,0,824)
            type("Rebuild 3 layers.",967,245,102,paper,-0.056,bold,0,839)
        }}
    }
    if t>=11.36{
        rise(t,11.36){
            type("Recompose scenes 3 and 5.",84,288,129,paper,-0.059,bold,0,1740)
        }
    }
    for i in 0...5{
        let x=92+Double(i)*slot
        let u=pop(td,0.22+0.088*Double(i),0.67)
        fade(u){
            if i<5 {
                let keepT=pop(t,6.08+0.08*Double(i),0.40)
                let kick=pop(t,11.63+0.1*Double(i),0.37)
                let hot=(i==2 || i==4)
                let offset=hot ? -19*kick : 0
                stage(x+(1-u)*710,y+offset,0,1) {
                    let halo=hot ? kick : 0
                    if halo>0 {box(-6,-6,340,216,red,21,halo)}
                    scene(i,t,1,kick>0 && hot)
                    if !hot {box(0,0,328,204,ink,16,0.65*last)}
                    box(13,12,64,43,ink,7,0.91)
                    label(String(format:"%02d",i+1),45,42,paper,24,0.5)
                    let d=keepT*(1-last)
                    if d>0 {
                        dot(291,34,24*d,mint)
                        check(291,34,13*d,ink)
                    }
                    type(names[i],0,259,43,hot && last>0.7 ? red : paper,-0.036,bold)
                }
            }
            if i<5{
                for j in 1..<6{
                    let u=x+Double(j)*slot/6
                    line(u,y-24,u,y-14,muted,1.6,0.4)
                }
            }
            line(x-1,y-36,x-1,y-14,muted,2)
            if pack<1{fade(1-pack){label(labelTime[i],x,y-58,muted,22, i==5 ? 1:0)}}
        }
    }
    if t<6.5{
        let u=smooth(td,0.31,2.24)
        fade(1-pack){
            let x=92+1736*u
            line(x,y-13,x,y+212,paper,3)
            poly([p(x-10,y-14),p(x+10,y-14),p(x,y+2)],paper)
            rise(td,0.96){
                type("The price appears in three places.",91,923,72,paper,-0.04,plain)
                box(1440,842,377,106,red,53)
                type("$29",1489,918,67,ink)
                arrow(1622,896,48,ink,6)
                type("$24",1694,918,67,ink)
            }
        }
    }
    let showLayers=pop(t,6.4,0.36)*(1-smooth(t,11.08,0.29))
    if showLayers>0 {
        fade(showLayers){
            for i in [2,4]{
                let x=92+slot*Double(i)+164
                let uj=pop(t,i==2 ? 6.59 : 9.01,0.64)
                line(x,588,x,588+(i==2 ? 209:325)*uj,red,3,0.55)
            }
            rowTrack(2,647,"Voiceover",t,6.58)
            rowTrack(2,758,"Captions",t,7.52)
            rowTrack(4,869,"Price graphic",t,8.43)
            rise(t,9.22){
                let x=1310.0
                dot(x,1011,16,mint)
                check(x,1011,8,ink)
                label("3 OF 3 LAYERS REBUILT",x+31,1020,mint,26)
            }
        }
    }
    if t>11.7 {
        let u=smooth(t,11.84,1.72), x=93.0+1734*u
        fade(last){
            box(92,771,1738,17,0x303438,8)
            box(92,771,1738*u,17,mint,8)
            dot(x,779,14,mint)
            type("Export the full 15-second ad.",90,930,79,paper,-0.044,bold)
            label("\(Int(round(100*u)))%",1825,927,mint,54,1)
        }
    }
}
func cost(_ t:Double) {
    let dt=t-14.05
    box(0,0,1920,1080,paper)
    logo(89,74,0.91,ink)
    label("SIMULATED CREDITS",1828,110,ink,30,1)
    rise(dt,0.00){type("What did the edit cost?",81,304,136,ink,-0.055,bold,0,1760)}
    for i in 0..<2 {
        let y=Double(i)*259+373, amt=i==0 ? 100 : 12
        let c=(i==0 ? ink:red)
        let progress=pop(dt,0.27+0.57*Double(i),0.94)
        rise(dt,0.21+0.33*Double(i)){
            label(i==0 ? "FULL REBUILD":"SELECTIVE REBUILD",99,y+50,ink,31)
            for k in 0..<50{
                let x=99+24.8*Double(k)
                box(x,y+93,17.4,101,ink,5,0.09)
                let kprog=range(progress*Double(amt)/2,Double(k),1)
                if kprog>0 {box(x,y+194-kprog*101,17.4,kprog*101,c,4)}
            }
            type("\(Int(round(Double(amt)*progress)))",1814,y+193,247,c,-0.07,bold,1)
        }
    }
    rise(dt,1.57){
        line(96,901,1821,901,ink,2,0.25)
        type("Both include the final export.",96,990,58,ink,-0.04,plain)
        label("ILLUSTRATION ONLY",1818,985,ink,26,1)
    }
}
func outputCard(_ x:Double,_ y:Double,_ tilt:Double,_ scale:Double,_ old:Bool,_ t:Double) {
    stage(x,y,tilt,scale){
        let c=old ? red : mint
        g.setShadow(offset:CGSize(width:12,height:-25),blur:53,color:hex(ink,0.60))
        box(-383,-278,766,556,old ? 0x302123 : 0x1d2c27,35)
        g.setShadow(offset:.zero,blur:0,color:nil)
        label(old ? "V1    /    ARRIVED LATE" : "V2    /    CURRENT",-336,-201,c,30)
        if !old { dot(310,-214,24,mint);check(310,-215,14,ink)}
        stage(-341,-160){scene(4,t,682.0/328.0,true,old)}
        if old {
            let k=pop(t,19.59,0.29)
            fade(k){
                box(-340,-159,682,424,ink,34,0.53)
                stage(0,50,-11,1+0.45*(1-k)){
                    box(-304,-92,608,184,ink,20)
                    box(-296,-84,592,168,red,15)
                    type("BLOCKED",0,42,113,ink,-0.052,bold,0.5)
                }
            }
        }
    }
}
func stale(_ t:Double) {
    let dt=t-17.44
    box(0,0,1920,1080,ink)
    let u=smooth(t,17.84,0.66)
    let k=pop(t,18.19,0.73)
    let approve=smooth(t,19.86,0.23)
    let clear=smooth(t,20.53,0.72)
    let staleX=2870-1510*k+1180*clear
    bloom(489,687,620,0x466952,0.52)
    bloom(staleX,680,660,0x8c3325,0.40)
    frameLabel("KITE   /   EXPORT QUEUE","2 VERSIONS")
    if t<20.09 {
        fade(1-approve){
            g.translateBy(x:0,y:-93*approve)
            rise(dt,0){type("The old price arrives late.",80,295,124,paper,-0.059,bold,0,1760)}
        }
    }
    if t>=20.09 {
        rise(t,20.09){type("Keep the approved cut.",80,295,124,paper,-0.059,bold,0,1760)}
    }
    let xpos=956-444*u+438*clear, sz=0.96+0.09*clear
    outputCard(xpos,677+sin(dt*3)*7,-3*u+3*clear,sz,false,t)
    if k>0 {outputCard(staleX,682+cos(dt*2)*8,4+7*clear,0.96,true,t)}
}
func splice(_ t:Double,_ middle:Double,_ c:Int){
    guard abs(t-middle)<0.20 else {return}
    let progress=range(t,middle-0.20,0.40)
    let x=lerp(2750,-3350,progress)
    stage(x,0,0,1){
        for j in 0...2{
            let a=Double(j), left=1080*a
            let col=[red,c,red][j]
            poly([p(left,0),p(left+1082,0),p(left+642,1080),p(left-440,1080)],col)
        }
    }
}
func paint(_ t:Double){
    if t<3.33 {hero(t)}
    else if t<14.05 {timeline(t)}
    else if t<17.44 {cost(t)}
    else if t<22.1 {stale(t)}
    else {hero(t-22.1,true)}
    splice(t,3.33,ink)
    splice(t,14.05,paper)
    splice(t,17.44,ink)
    splice(t,22.1,mint)
}
func emit(_ t:Double) {
    autoreleasepool{paint(t);FileHandle.standardOutput.write(base)}
}
if CommandLine.arguments.count>1 {
    for at in CommandLine.arguments.dropFirst(){emit(Double(at)!)}
} else {
    guard can != nil else {fatalError("Render requires ../site/assets/kite.png")}
    for frame in 0..<frames{emit(Double(frame)/Double(fps))}
}
