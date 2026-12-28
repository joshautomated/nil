//+------------------------------------------------------------------+
//|                                                             Nil  |
//|                           The trading robot that does nothing.   |
//|                                       joshautomated.com/nil      |
//+------------------------------------------------------------------+
// He sleeps on your chart and keeps score. Every finished week in which you closed a trade is one match:
//   you made money    -> your point
//   you lost money    -> his point, because he made exactly 0.00
// There is no order function in this file. Search for OrderSend: this comment is the only place you will find it.
#property strict
#property copyright "JOSH AUTOMATED"
#property link      "https://joshautomated.com/nil"
#property version   "1.00"
#property icon      "img\\nil.ico"
#property description "Nil is a trading robot that does nothing. He has never lost a trade. He has never made one."
#property description "He sleeps on your chart and keeps score: your finished trading weeks against doing nothing."
#property description "He places no orders, needs no DLL and sends nothing anywhere. Algo Trading can stay off."
#resource "img\\nil.bmp"
#resource "img\\wake.bmp"
#resource "img\\share.bmp"
#include <Canvas\Canvas.mqh>

enum ENUM_PLACE
  {
   BottomRight, // Bottom right
   BottomLeft,  // Bottom left
   TopRight,    // Top right
   TopLeft      // Top left
  };
input ENUM_PLACE InpPlace = BottomRight; // Where he sleeps
input double     InpSize  = 1.0;         // Size (0.6 to 2.0)
input int        InpWeeks = 12;          // How many trading weeks count (1 to 52)
input bool       InpMoney = true;        // Show this week's money on the chart

#define PRE    "NIL_"
#define FRAMES 12
#define NAVY   0xFF0B1F55
#define ORANGE 0xFFFFD38A
#define WHITE  0xFFF7F4EC
#define SOFT   0xFFA9C4F5
#define GOOD   0xFF5BE29B
#define BAD    0xFFFF8E7A
#define SBX1   372 // where the numbers stand on the scoreboard of the picture
#define SBX2   528
#define SBY    262

//==== a canvas whose pixels can be read and written directly
class CPad : public CCanvas
  {
public:
   void              Keep(uint &d[]) { ArrayCopy(d,m_pixels); }
   void              Back(const uint &s[]) { ArrayCopy(m_pixels,s); }
   void              Mix(const int x,const int y,const uint c,double k)
     {
      if(x<0 || y<0 || x>=m_width || y>=m_height || k<=0) return;
      if(k>1) k=1;
      int  i=y*m_width+x;
      uint o=m_pixels[i];
      double oa=(o>>24)/255.0, a=k+oa*(1-k);
      if(a<=0) return;
      double r=(((c>>16)&255)*k+((o>>16)&255)*oa*(1-k))/a, g=(((c>>8)&255)*k+((o>>8)&255)*oa*(1-k))/a, b=((c&255)*k+(o&255)*oa*(1-k))/a;
      m_pixels[i]=((uint)MathRound(a*255)<<24)|((uint)MathRound(r)<<16)|((uint)MathRound(g)<<8)|(uint)MathRound(b);
     }
   uint              Px(const int i) const { return m_pixels[i]; }
  };
CPad   g_card, g_pic;
uint   g_nil[], g_wake[], g_plate[], g_small[], g_smallw[];
uint   g_nw=0, g_nh=0, g_ww=0, g_wh=0;
double g_s=1;
int    g_w=0, g_h=0, g_x=0, g_y=0, g_sx=0, g_sy=0, g_sw=0, g_sh=0;
int    g_frame=0;
bool   g_fold=false, g_down=false, g_drag=false, g_ready=false, g_dirty=true;
int    g_dx=0, g_dy=0, g_px=0, g_py=0;
bool   g_scroll=true, g_moves=false;
uint   g_uncount=0, g_awake=0, g_saytill=0, g_saynext=0;
string g_say="";
//--- the score
int    g_you=0, g_him=0, g_used=0, g_idle=0;
double g_week=0, g_money=0; // this week and all counted weeks, trades that are still open included
int    g_weekn=0;

double Lim(const double v,const double a,const double b) { return MathMax(a,MathMin(b,v)); }
int    U(const double v) { return (int)MathRound(v*g_s); }

//==== what he says
string Pick(const string all) { string p[]; int n=StringSplit(all,'|',p); return n>0?p[MathRand()%n]:""; }
void   Say(const string t,const int seconds) { g_say=t; g_saytill=GetTickCount()+1000*seconds; g_dirty=true; }
void   Wake(const string t) { g_awake=GetTickCount()+4500; Say(t,9); }
string Idle()
  {
   if(g_used==0 && g_weekn==0) return Pick("0 : 0. You are level with him.|No trades yet. He likes you.");
   if(g_him-g_you>=4 && Side(g_money)<0 && MathRand()%4==0) return "One of our robots can trade. It mostly says no.";
   return Pick("He has not moved.|Zzz.|Drawdown: 0.00%. Again.|Losing trades: none. Ever.|Nothing happened. As planned.|He made 0.00 today. As planned.|His plan for today: this.|No spread paid since the beginning.");
  }

//==== the score, from the history of this account
int    Side(const double v) { return v>0.005?1:(v<-0.005?-1:0); }
datetime Monday(const datetime t) { MqlDateTime d; TimeToStruct(t,d); return (datetime)(t-t%86400-((d.day_of_week+6)%7)*86400); }
void   Count()
  {
   datetime now=TimeTradeServer(); if(now<=0) now=TimeCurrent(); if(now<=0) now=TimeLocal();
   datetime wk=Monday(now); double sum[53]; int cnt[53]; ArrayInitialize(sum,0); ArrayInitialize(cnt,0);
   if(!HistorySelect((datetime)(wk-52*604800),(datetime)(now+86400))) return;
   int n=HistoryDealsTotal();
   for(int i=0;i<n;i++)
     {
      ulong id=HistoryDealGetTicket(i); if(id==0) continue;
      long ty=HistoryDealGetInteger(id,DEAL_TYPE); if(ty!=DEAL_TYPE_BUY && ty!=DEAL_TYPE_SELL) continue; // deposits and bonuses are no trades
      datetime t=(datetime)HistoryDealGetInteger(id,DEAL_TIME); int k=(t>=wk?0:1+(int)((wk-1-t)/604800)); if(k<0 || k>52) continue;
      sum[k]+=HistoryDealGetDouble(id,DEAL_PROFIT)+HistoryDealGetDouble(id,DEAL_SWAP)+HistoryDealGetDouble(id,DEAL_COMMISSION)+HistoryDealGetDouble(id,DEAL_FEE);
      if(HistoryDealGetInteger(id,DEAL_ENTRY)!=DEAL_ENTRY_IN) cnt[k]++;
     }
   // what is still open counts as well: a loss does not go away by not closing it
   for(int i=PositionsTotal()-1;i>=0;i--) { ulong id=PositionGetTicket(i); if(id==0) continue; sum[0]+=PositionGetDouble(POSITION_PROFIT)+PositionGetDouble(POSITION_SWAP); cnt[0]++; }
   double money=sum[0]; int you=0,him=0,used=0,idle=0,most=(int)Lim(InpWeeks,1,52);
   for(int k=1;k<=52 && used<most;k++)
     {
      if(cnt[k]==0) { if(k<=most) idle++; continue; }
      used++; money+=sum[k]; if(sum[k]>0.005) you++; else if(sum[k]<-0.005) him++;
     }
   if(you!=g_you || him!=g_him || used!=g_used || idle!=g_idle || Side(sum[0])!=Side(g_week) || Side(money)!=Side(g_money) || (InpMoney && MathAbs(sum[0]-g_week)>0.004) || cnt[0]!=g_weekn) g_dirty=true;
   g_you=you; g_him=him; g_used=used; g_idle=idle; g_week=sum[0]; g_money=money; g_weekn=cnt[0];
  }
// Weeks can be won while the money is lost, so the money has the last word.
string Verdict(const bool mine)
  {
   int m=Side(g_money); if(g_used==0 && g_weekn==0) return mine?"Me against a robot|that does nothing.":"0 : 0. Level with him.";
   if(g_you>g_him && m<0) return mine?"I won more weeks.|He kept more money.":"He kept more money.";
   if(g_you<g_him && m>0) return mine?"He won more weeks.|I made more money.":"You made more money.";
   if(m>0) return mine?"I beat a robot|that does nothing.":"On money you are ahead.";
   if(m<0) return mine?"I lost to a robot|that does nothing.":"On money he is ahead.";
   return mine?"I drew with a robot|that does nothing.":"On money you are level.";
  }

//==== drawing
void   Shrink(const uint &s[],const int sw,const int sh,const int fx,const int fw,uint &d[],const int off,const int dw,const int dh)
  {
   // one frame of a wide picture, made smaller or larger, with every source pixel counted
   double kx=(double)fw/dw, ky=(double)sh/dh;
   for(int y=0;y<dh;y++)
      for(int x=0;x<dw;x++)
        {
         double x0=x*kx,x1=(x+1)*kx,y0=y*ky,y1=(y+1)*ky,a=0,r=0,g=0,b=0,w=0;
         for(int j=(int)y0;j<y1 && j<sh;j++)
           {
            double wy=MathMin(y1,j+1)-MathMax(y0,j); if(wy<=0) continue;
            for(int i=(int)x0;i<x1 && i<fw;i++)
              {
               double q=wy*(MathMin(x1,i+1)-MathMax(x0,i)); if(q<=0) continue; uint c=s[j*sw+fx+i]; double ca=(c>>24)/255.0*q;
               a+=ca; r+=((c>>16)&255)*ca; g+=((c>>8)&255)*ca; b+=(c&255)*ca; w+=q;
              }
           }
         uint o=0; if(a>0.001 && w>0) o=((uint)MathRound(255*a/w)<<24)|((uint)MathRound(r/a)<<16)|((uint)MathRound(g/a)<<8)|(uint)MathRound(b/a);
         d[off+y*dw+x]=o;
        }
  }
void   Rnd(CPad &p,const double u,const double x,const double y,const double w,const double h,const double r,const uint c1,const uint c2)
  {
   // a rounded box, its colour running from c1 on top to c2 at the bottom
   int x0=(int)MathRound(x*u),y0=(int)MathRound(y*u),x1=(int)MathRound((x+w)*u),y1=(int)MathRound((y+h)*u); double q=r*u;
   for(int j=y0;j<y1;j++)
     {
      double k=(double)(j-y0)/MathMax(1,y1-y0-1); uint c=0;
      for(int s=0;s<24;s+=8) c|=((uint)MathRound(((c1>>s)&255)*(1-k)+((c2>>s)&255)*k))<<s;
      for(int i=x0;i<x1;i++)
        {
         double dx=(i<x0+q?x0+q-i-.5:(i>=x1-q?i+.5-(x1-q):0)), dy=(j<y0+q?y0+q-j-.5:(j>=y1-q?j+.5-(y1-q):0));
         p.Mix(i,j,c,(dx>0 && dy>0)?Lim(q-MathSqrt(dx*dx+dy*dy)+.5,0,1):1);
        }
     }
  }
void   Txt(CPad &p,const double u,const double x,const double y,const string t,const double px,const bool bold,const uint c,const uint al)
  {
   p.FontSet("Arial",(int)MathMax(9,MathRound(px*u)),(bold?FW_BOLD:FW_NORMAL)); p.TextOut((int)MathRound(x*u),(int)MathRound(y*u),t,c,al);
  }
string Cash(const double v) { return (v>0?"+":(v<0?ShortToString(0x2212):""))+DoubleToString(MathAbs(v),2); }
void   Flip(const double x,const int n,const uint c)
  {
   // one window of a split-flap board in its brass frame
   Rnd(g_card,g_s,x,31,56,68,11,0xCB9F50,0x8A672E); Rnd(g_card,g_s,x+2,33,52,64,9,0x1D212C,0x06080D);
   Txt(g_card,g_s,x+28,65,IntegerToString(n),(n>9?37:42),true,c,TA_CENTER|TA_VCENTER); Rnd(g_card,g_s,x+2,64.2,52,1.5,0,0x05070C,0x05070C);
  }
void   Plate()
  {
   // everything that stands still
   g_card.Erase(0x00000000);
   if(g_fold)
     {
      Rnd(g_card,g_s,0,0,132,112,14,0x114494,0x0A1A44); Txt(g_card,g_s,66,94,IntegerToString(g_you)+" : "+IntegerToString(g_him),19,true,WHITE,TA_CENTER|TA_VCENTER);
     }
   else
     {
      Rnd(g_card,g_s,0,0,352,196,16,0x114494,0x0A1A44);
      Txt(g_card,g_s,232,20,"You",12,true,SOFT,TA_CENTER|TA_VCENTER); Txt(g_card,g_s,304,20,"Nil",12,true,ORANGE,TA_CENTER|TA_VCENTER);
      Flip(204,g_you,WHITE); Flip(276,g_him,ORANGE);
      Txt(g_card,g_s,268,113,(g_used==0?"no finished trading week yet":(g_used==1?"your last trading week":"your last "+IntegerToString(g_used)+" trading weeks")),12,false,SOFT,TA_CENTER|TA_VCENTER);
      string w; uint c=SOFT; if(g_weekn==0) w="This week: nothing yet. Good."; else { c=(g_week>0?GOOD:(g_week<0?BAD:SOFT)); w=(InpMoney?"This week: "+Cash(g_week):(g_week>0?"This week: ahead of him":(g_week<0?"This week: behind him":"This week: level"))); }
      Txt(g_card,g_s,268,129,Verdict(false),13,true,(Side(g_money)>0?GOOD:(Side(g_money)<0?BAD:SOFT)),TA_CENTER|TA_VCENTER); Txt(g_card,g_s,268,144,w,11,false,c,TA_CENTER|TA_VCENTER);
      Txt(g_card,g_s,16,164,g_say,13,true,WHITE,TA_LEFT|TA_VCENTER); Txt(g_card,g_s,16,182,"joshautomated.com/nil",11,false,SOFT,TA_LEFT|TA_VCENTER);
      Rnd(g_card,g_s,268,155,72,28,14,0x3F7BFF,0x2A5BE0); Txt(g_card,g_s,304,169,"Share",13,true,WHITE,TA_CENTER|TA_VCENTER);
     }
   Rnd(g_card,g_s,(g_fold?110:330),6,14,14,7,0x24539F,0x24539F); Txt(g_card,g_s,(g_fold?117:337),12.5,(g_fold?"+":ShortToString(0x2013)),12,true,WHITE,TA_CENTER|TA_VCENTER);
   g_card.Keep(g_plate); g_dirty=false;
  }
void   Paint()
  {
   if(!g_ready) return;
   uint now=GetTickCount(); if(g_say!="" && (int)(now-g_saytill)>0) { if((int)(now-g_saynext)>0) { Say(Idle(),14); g_saynext=now+15000; } }
   if(g_dirty) Plate(); else g_card.Back(g_plate);
   bool aw=(int)(g_awake-now)>0 && g_awake!=0; int f=g_frame%FRAMES, n=g_sw*g_sh;
   for(int y=0;y<g_sh;y++) for(int x=0;x<g_sw;x++) { uint c=(aw?g_smallw[y*g_sw+x]:g_small[f*n+y*g_sw+x]); uint a=c>>24; if(a>0) g_card.Mix(g_sx+x,g_sy+y,c,a/255.0); }
   if(!aw) for(int i=0;i<3;i++) { double t=MathMod(g_frame/30.0+i/3.0,1.0), k=MathMin(1,MathMin(6*t,4*(1-t))); if(k>.05) { uint c=0xFF000000; for(int s=0;s<24;s+=8) c|=((uint)MathRound(((0x12418E>>s)&255)*(1-k)+((0x8FE4FF>>s)&255)*k))<<s; Txt(g_card,g_s,(g_fold?76:112)+16*t+3*MathSin(6*t+i),(g_fold?26:40)-(g_fold?17:26)*t,"z",9+9*t,true,c,TA_CENTER|TA_VCENTER); } }
   g_card.Update(true);
  }
void   Place(int x,int y)
  {
   int cw=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS), ch=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS,0);
   g_x=(int)Lim(x,0,MathMax(0,cw-g_w)); g_y=(int)Lim(y,0,MathMax(0,ch-g_h)); ObjectSetInteger(0,PRE+"CARD",OBJPROP_XDISTANCE,g_x); ObjectSetInteger(0,PRE+"CARD",OBJPROP_YDISTANCE,g_y);
  }
bool   Build(const bool corner)
  {
   int dpi=(int)TerminalInfoInteger(TERMINAL_SCREEN_DPI); g_s=Lim(InpSize,.6,2.0)*(dpi>0?Lim(dpi/96.0,1,3):1);
   int ox=g_x+g_w, oy=g_y+g_h; g_w=U(g_fold?132:352); g_h=U(g_fold?112:196); g_card.Destroy();
   if(!g_card.CreateBitmapLabel(0,0,PRE+"CARD",0,0,g_w,g_h,COLOR_FORMAT_ARGB_NORMALIZE)) { Print("Nil could not lie down here, error ",GetLastError()); return false; }
   ObjectSetInteger(0,PRE+"CARD",OBJPROP_ZORDER,1000); ObjectSetString(0,PRE+"CARD",OBJPROP_TOOLTIP,"\n"); ObjectSetInteger(0,PRE+"CARD",OBJPROP_BACK,false);
   g_sw=U(g_fold?112:190); g_sh=(int)MathRound((double)g_sw*g_nh/(g_nw/FRAMES)); g_sx=U(g_fold?8:2); g_sy=U(g_fold?8:18);
   ArrayResize(g_small,g_sw*g_sh*FRAMES); for(int i=0;i<FRAMES;i++) Shrink(g_nil,(int)g_nw,(int)g_nh,i*(int)(g_nw/FRAMES),(int)(g_nw/FRAMES),g_small,i*g_sw*g_sh,g_sw,g_sh);
   ArrayResize(g_smallw,g_sw*g_sh); Shrink(g_wake,(int)g_ww,(int)g_wh,0,(int)g_ww,g_smallw,0,g_sw,g_sh);
   int cw=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS), ch=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS,0), m=U(14);
   if(corner) { bool r=(InpPlace==BottomRight || InpPlace==TopRight), b=(InpPlace==BottomRight || InpPlace==BottomLeft); Place(r?cw-g_w-m:m,b?ch-g_h-m:m); }
   else Place(g_x+g_w/2>cw/2?ox-g_w:g_x,g_y+g_h/2>ch/2?oy-g_h:g_y);
   g_dirty=true; g_ready=true; return true;
  }

//==== the picture to share, as a PNG file. It shows the weeks, never the money.
uint   g_crc[256];
void   Crc() { for(uint n=0;n<256;n++) { uint c=n; for(int k=0;k<8;k++) c=((c&1)!=0?0xEDB88320^(c>>1):c>>1); g_crc[n]=c; } }
void   Add32(uchar &d[],const uint v) { int n=ArraySize(d); ArrayResize(d,n+4); d[n]=(uchar)(v>>24); d[n+1]=(uchar)((v>>16)&255); d[n+2]=(uchar)((v>>8)&255); d[n+3]=(uchar)(v&255); }
void   Chunk(uchar &out[],const string type,const uchar &data[])
  {
   int len=ArraySize(data); Add32(out,(uint)len); int at=ArraySize(out); ArrayResize(out,at+4+len); for(int i=0;i<4;i++) out[at+i]=(uchar)StringGetCharacter(type,i); if(len>0) ArrayCopy(out,data,at+4,0,len);
   uint c=0xFFFFFFFF; for(int i=at;i<at+4+len;i++) c=g_crc[(c^out[i])&255]^(c>>8); Add32(out,c^0xFFFFFFFF);
  }
bool   Png(CPad &p,const string file)
  {
   int w=p.Width(),h=p.Height(); uchar raw[]; ArrayResize(raw,h*(1+3*w)); int k=0;
   for(int y=0;y<h;y++)
     {
      raw[k++]=1; uint l=0; for(int x=0;x<w;x++) { uint c=p.Px(y*w+x); raw[k++]=(uchar)((((c>>16)&255)-((l>>16)&255))&255); raw[k++]=(uchar)((((c>>8)&255)-((l>>8)&255))&255); raw[k++]=(uchar)(((c&255)-(l&255))&255); l=c; }
     }
   uchar key[],z[]; if(CryptEncode(CRYPT_ARCH_ZIP,raw,key,z)<=0 || ArraySize(z)<8 || z[0]!=0x78) { Print("Nil could not pack the picture, error ",GetLastError()); return false; }
   Crc(); uchar out[8]={0x89,0x50,0x4E,0x47,0x0D,0x0A,0x1A,0x0A}, d[]; ArrayResize(d,8); ArrayCopy(d,out); uchar hd[]; Add32(hd,(uint)w); Add32(hd,(uint)h); int n=ArraySize(hd); ArrayResize(hd,n+5); hd[n]=8; hd[n+1]=2; hd[n+2]=0; hd[n+3]=0; hd[n+4]=0; uchar none[];
   Chunk(d,"IHDR",hd); Chunk(d,"IDAT",z); Chunk(d,"IEND",none);
   int f=FileOpen(file,FILE_WRITE|FILE_BIN); if(f==INVALID_HANDLE) { Print("Nil could not write the picture, error ",GetLastError()); return false; } FileWriteArray(f,d); FileClose(f); return true;
  }
void   Share()
  {
   uint s[],w=0,h=0; if(!ResourceReadImage("::img\\share.bmp",s,w,h)) { Say("No picture today.",6); return; }
   int n=ArraySize(s); for(int i=0;i<n;i++) s[i]|=0xFF000000; if(!g_pic.Create(PRE+"PIC",(int)w,(int)h,COLOR_FORMAT_XRGB_NOALPHA)) { Say("No picture today.",6); return; }
   g_pic.Back(s); double u=w/800.0; string a=IntegerToString(g_you),b=IntegerToString(g_him);
   string v[]; StringSplit(Verdict(true),'|',v); Txt(g_pic,u,400,36,v[0],46,true,WHITE,TA_CENTER|TA_VCENTER); Txt(g_pic,u,400,86,v[1],46,true,WHITE,TA_CENTER|TA_VCENTER);
   Txt(g_pic,u,SBX1,SBY,a,112,true,WHITE,TA_CENTER|TA_VCENTER); Txt(g_pic,u,SBX2,SBY,b,112,true,ORANGE,TA_CENTER|TA_VCENTER);
   Txt(g_pic,u,400,732,(g_used==0?"The first week is still running":(g_used==1?"My last trading week":"My last "+IntegerToString(g_used)+" trading weeks")),27,false,WHITE,TA_CENTER|TA_VCENTER); Txt(g_pic,u,400,769,"joshautomated.com/nil",30,true,ORANGE,TA_CENTER|TA_VCENTER);
   MqlDateTime d; TimeToStruct(TimeLocal(),d); string f=StringFormat("Nil\\Me-against-Nil-%04d-%02d-%02d.png",d.year,d.mon,d.day); bool ok=Png(g_pic,f); g_pic.Destroy();
   if(ok) { Print("Nil: your picture is in MQL5\\Files\\",f); Say("Saved: File, Open Data Folder, MQL5, Files, Nil",25); } else Say("No picture today.",6);
  }

//==== events
bool   Quiet() { return MQLInfoInteger(MQL_TESTER)!=0 && MQLInfoInteger(MQL_VISUAL_MODE)==0; }
int    OnInit()
  {
   if(Quiet()) return INIT_SUCCEEDED; // in the Strategy Tester he does what he always does
   MathSrand((int)(GetTickCount()^(uint)ChartID())); if(!ResourceReadImage("::img\\nil.bmp",g_nil,g_nw,g_nh) || !ResourceReadImage("::img\\wake.bmp",g_wake,g_ww,g_wh)) { Print("Nil: a picture is missing, error ",GetLastError()); return INIT_FAILED; }
   g_scroll=ChartGetInteger(0,CHART_MOUSE_SCROLL)!=0; g_moves=ChartGetInteger(0,CHART_EVENT_MOUSE_MOVE)!=0; ChartSetInteger(0,CHART_EVENT_MOUSE_MOVE,true); Count(); g_say=(g_used==0?"Hello. Do not mind him.":(Side(g_money)<0?"He is ahead. He is asleep.":(Side(g_money)>0?"You are ahead. He does not know yet.":"Level. With somebody who sleeps."))); g_saytill=GetTickCount()+12000; g_saynext=0;
   if(!Build(true)) return INIT_FAILED; Paint(); EventSetMillisecondTimer(120); return INIT_SUCCEEDED;
  }
void   OnDeinit(const int why) { EventKillTimer(); g_card.Destroy(); g_pic.Destroy(); ObjectsDeleteAll(0,PRE); if(g_ready) { ChartSetInteger(0,CHART_MOUSE_SCROLL,g_scroll); ChartSetInteger(0,CHART_EVENT_MOUSE_MOVE,g_moves); } ChartRedraw(); }
void   OnTick() { } // this is the whole strategy
void   OnTimer() { if(!g_ready) return; g_frame++; if(++g_uncount>=250) { g_uncount=0; Count(); } Paint(); }
void   OnTradeTransaction(const MqlTradeTransaction &tr,const MqlTradeRequest &rq,const MqlTradeResult &rs)
  {
   if(!g_ready || tr.type!=TRADE_TRANSACTION_DEAL_ADD || !HistoryDealSelect(tr.deal)) return;
   long ty=HistoryDealGetInteger(tr.deal,DEAL_TYPE); if(ty!=DEAL_TYPE_BUY && ty!=DEAL_TYPE_SELL) return;
   if(HistoryDealGetInteger(tr.deal,DEAL_ENTRY)==DEAL_ENTRY_IN) Wake(Pick("You again?|Was that necessary?|He heard that.|Bold. He would not have."));
   else { double v=HistoryDealGetDouble(tr.deal,DEAL_PROFIT)+HistoryDealGetDouble(tr.deal,DEAL_SWAP)+HistoryDealGetDouble(tr.deal,DEAL_COMMISSION); if(v>=0) Wake(Pick("Nice one. Now sit down.|Good. He is still asleep, more or less.|Take it and lie down.")); else Say(Pick("He did not see that.|He slept through it.|Somewhere, a robot made 0.00."),10); }
   Count();
  }
bool   In(const int x,const int y,const double a,const double b,const double w,const double h) { return x>=g_x+U(a) && y>=g_y+U(b) && x<g_x+U(a+w) && y<g_y+U(b+h); }
void   Click(const int x,const int y)
  {
   if(In(x,y,(g_fold?102:322),0,30,28)) { g_fold=!g_fold; Build(false); Paint(); return; }
   if(!g_fold && In(x,y,262,149,84,40)) { Share(); Paint(); return; }
   if(In(x,y,0,0,(g_fold?132:176),(g_fold?112:150))) { Wake(Pick("He opened one eye. That was all.|Do not wake him for this.|Still nothing.|Shh.")); Paint(); }
  }
void   OnChartEvent(const int id,const long &lp,const double &dp,const string &sp)
  {
   if(!g_ready) return;
   if(id==CHARTEVENT_CHART_CHANGE) { Place(g_x,g_y); return; }
   if(id!=CHARTEVENT_MOUSE_MOVE) return;
   int x=(int)lp, y=(int)dp; bool left=((uint)StringToInteger(sp)&1)!=0, on=(x>=g_x && y>=g_y && x<g_x+g_w && y<g_y+g_h);
   if(left && !g_down) { g_down=true; g_drag=false; g_px=(on?x:-1); g_py=y; g_dx=x-g_x; g_dy=y-g_y; if(on) { g_scroll=ChartGetInteger(0,CHART_MOUSE_SCROLL)!=0; ChartSetInteger(0,CHART_MOUSE_SCROLL,false); } }
   else if(left && g_px>=0) { if(!g_drag && MathAbs(x-g_px)+MathAbs(y-g_py)>5) g_drag=true; if(g_drag) { Place(x-g_dx,y-g_dy); ChartRedraw(); } }
   else if(!left && g_down) { bool was=g_px>=0, dr=g_drag; g_down=false; g_drag=false; if(was) { ChartSetInteger(0,CHART_MOUSE_SCROLL,g_scroll); if(!dr) Click(x,y); } g_px=-1; }
  }
double OnTester() { return 0.0; } // his result, every time
//+------------------------------------------------------------------+
