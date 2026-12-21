//+------------------------------------------------------------------+
//|                                               VahidTradeBot.mq5  |
//|     پلتفرم معامله — بات متاتریدر ۵ با توجه به اسپرد بروکر          |
//|     https://vahid1426.github.io/vahid-estate/trade.html             |
//+------------------------------------------------------------------+
#property copyright "Vahid"
#property link      "https://vahid1426.github.io/vahid-estate/trade.html"
#property version   "1.00"
#property description "بات معامله متاتریدر ۵: بررسی روزانهٔ نمادها، سیگنال با درصد اطمینان از EMA/RSI/MACD/حجم، بررسی اسپرد لحظه‌ای، سفارش limit با حد ضرر و هدف، گزارش روزانه به فایل و ایمیل."

//+------------------------------------------------------------------+
//| ورودی‌ها                                                          |
//+------------------------------------------------------------------+
input group "عمومی"
input string   InpSymbols            = "BTCUSD,ETHUSD,XAUUSD,EURUSD,GBPUSD"; // فهرست نمادها (با کاما جدا کنید — نام دقیق Market Watch)
input bool     InpUseChartSymbol     = true;      // نماد چارت هم بررسی شود
input string   InpAutoTime           = "09:30";   // ساعت اجرای روزانه (HH:MM به وقت سرور)
input bool     InpAutoRun            = true;      // اجرای خودکار روزانه (روزی یک‌بار)
input bool     InpDryRun             = true;      // آزمون خشک (سفارش واقعی ثبت نشود)
input int      InpOrderExpireHours   = 24;        // لغو سفارش limit پرنشده پس از چند ساعت (۰ = بدون انقضا)
input bool     InpShowPanel          = true;      // پنل و دکمهٔ توقف اضطراری روی چارت
input int      InpMagic              = 1426;      // Magic number
input int      InpSlippagePoints     = 20;        // لغزش مجاز (point)

input group "سیگنال و اسپرد"
input int      InpMinConfidence      = 85;        // حداقل اطمینان (٪)
input double   InpMinCostRatio       = 5.0;       // حداقل نسبت سود هدف به هزینه
input double   InpMaxSpreadPct        = 0.10;      // حداکثر اسپرد مجاز (٪)
input double   InpFeePct              = 0.0;       // کارمزد هر طرف (٪) — فارکس معمولاً ۰

input group "ریسک"
input double   InpRiskPct             = 0.5;       // ریسک هر معامله (٪ موجودی)
input int      InpMaxOpenTrades       = 3;         // حداکثر پوزیشن باز هم‌زمان
input int      InpMaxTradesPerDay     = 3;         // حداکثر معامله در روز
input double   InpMaxDailyLossPct     = 1.5;       // حداکثر ضرر روزانه (٪ موجودی)

input group "گزارش"
input bool     InpSaveReportFile      = true;      // ذخیرهٔ گزارش در MQL5\Files\VahidBot
input bool     InpSendEmail           = false;     // ارسال گزارش با SendMail (ابزارها ← تنظیمات ← ایمیل)
input bool     InpSendPush            = false;     // اعلان موبایل با SendNotification
input bool     InpAlertOnTrade        = true;      // هشدار روی چارت هنگام معامله

//+------------------------------------------------------------------+
//| ثابت‌ها                                                          |
//+------------------------------------------------------------------+
#define BTN_STOP       "VahidBot_StopBtn"
#define BTN_RUN        "VahidBot_RunBtn"
#define LBL_INFO       "VahidBot_Info"
#define GV_LASTDAY     "VahidBot_LastRunDay"
#define GV_STOP        "VahidBot_EmergencyStop"
#define GV_BALDAY      "VahidBot_BalDay"
#define GV_BALVAL      "VahidBot_BalVal"
#define HIST_BARS      320

//+------------------------------------------------------------------+
//| متغیرهای عمومی                                                    |
//+------------------------------------------------------------------+
string  gSymbols[];
int     gSymbolCount = 0;
bool    gEmergencyStop = false;
string  gLastInfo = "";
string  gAutoTime = "09:30";
string  gMonthsFa[12] = {"فروردین","اردیبهشت","خرداد","تیر","مرداد","شهریور","مهر","آبان","آذر","دی","بهمن","اسفند"};
ENUM_ORDER_TYPE_FILLING gFilling = ORDER_FILLING_FOK;
uint    gLastRetcode = 0;
string  gLastRetdesc = "";
ulong   gLastOrderTicket = 0;

//+------------------------------------------------------------------+
struct SigResult
{
   int    side;        // 1 = خرید، -1 = فروش، 0 = صبر
   int    confidence;  // 0..100
   double atr;
   double close;
   string reasons;
};

//+------------------------------------------------------------------+
//| ابزارهای متنی و عددی                                              |
//+------------------------------------------------------------------+
string TrimStr(string s)
{
   StringTrimLeft(s);
   StringTrimRight(s);
   return s;
}

string FaDigits(string s)
{
   int n = StringLen(s);
   if(n == 0) return s;
   ushort out[];
   ArrayResize(out, n);
   for(int i = 0; i < n; i++)
   {
      ushort c = StringGetCharacter(s, i);
      if(c >= '0' && c <= '9') c = (ushort)(0x06F0 + (c - '0'));
      else if(c == '.') c = 0x066B;
      out[i] = c;
   }
   return ShortArrayToString(out);
}

string Fa1(double v)
{
   if(!MathIsValidNumber(v)) return "—";
   double r = MathRound(v * 10.0) / 10.0;
   string s = DoubleToString(r, 1);
   if(StringLen(s) > 2 && StringSubstr(s, StringLen(s) - 2) == ".0") s = StringSubstr(s, 0, StringLen(s) - 2);
   return FaDigits(s);
}

string FaMoney(double v)
{
   if(!MathIsValidNumber(v)) return "—";
   return FaDigits(DoubleToString(v, 2));
}

string FaPercent(double v)
{
   if(!MathIsValidNumber(v)) return "—";
   return Fa1(v) + "٪";
}

string FaDate(datetime t)
{
   MqlDateTime dt;
   TimeToStruct(t, dt);
   int gy = dt.year, gm = dt.mon, gd = dt.day;
   int g_d_m[12] = {0,31,59,90,120,151,181,212,243,273,304,334};
   int gy2 = (gm > 2) ? (gy + 1) : gy;
   int days = 355666 + (365 * gy) + (gy2 + 3) / 4 - (gy2 + 99) / 100 + (gy2 + 399) / 400 + gd + g_d_m[gm - 1];
   int jy = -1595 + (33 * (days / 12053));
   days %= 12053;
   jy += 4 * (days / 1461);
   days %= 1461;
   if(days > 365)
   {
      jy += (days - 1) / 365;
      days = (days - 1) % 365;
   }
   int jm, jd;
   if(days < 186)
   {
      jm = 1 + days / 31;
      jd = 1 + (days % 31);
   }
   else
   {
      jm = 7 + (days - 186) / 30;
      jd = 1 + ((days - 186) % 30);
   }
   if(jm < 1) jm = 1;
   if(jm > 12) jm = 12;
   return FaDigits(IntegerToString(jd)) + " " + gMonthsFa[jm - 1] + " " + FaDigits(IntegerToString(jy));
}

string FaClock(datetime t)
{
   MqlDateTime dt;
   TimeToStruct(t, dt);
   return FaDigits(StringFormat("%02d:%02d", dt.hour, dt.min));
}

void AddLine(string &lines[], string s)
{
   int n = ArraySize(lines);
   ArrayResize(lines, n + 1);
   lines[n] = s;
}

string JoinLines(const string &lines[], string sep)
{
   string out = "";
   int n = ArraySize(lines);
   for(int i = 0; i < n; i++)
   {
      if(i > 0) out += sep;
      out += lines[i];
   }
   return out;
}

void PushReason(string &why[], string s)
{
   AddLine(why, "• " + s);
}

//+------------------------------------------------------------------+
//| شاخص‌ها (روی کندل‌های بسته‌شده — مثل نسخهٔ وب)                      |
//+------------------------------------------------------------------+
void CalcEma(const double &src[], int period, double &out[])
{
   int n = ArraySize(src);
   ArrayResize(out, n);
   ArrayInitialize(out, 0.0);
   if(n < period || period < 2) return;
   double k = 2.0 / (period + 1.0);
   double sum = 0.0;
   for(int i = 0; i < period; i++) sum += src[i];
   double e = sum / period;
   out[period - 1] = e;
   for(int i = period; i < n; i++)
   {
      e = src[i] * k + e * (1.0 - k);
      out[i] = e;
   }
}

void CalcRsi(const double &src[], int period, double &out[])
{
   int n = ArraySize(src);
   ArrayResize(out, n);
   ArrayInitialize(out, 0.0);
   if(n < period + 1) return;
   double gain = 0.0, loss = 0.0;
   for(int i = 1; i <= period; i++)
   {
      double d = src[i] - src[i - 1];
      if(d >= 0) gain += d; else loss -= d;
   }
   gain /= period;
   loss /= period;
   out[period] = (loss == 0.0) ? 100.0 : 100.0 - 100.0 / (1.0 + gain / loss);
   for(int i = period + 1; i < n; i++)
   {
      double d = src[i] - src[i - 1];
      gain = (gain * (period - 1) + (d > 0 ? d : 0)) / period;
      loss = (loss * (period - 1) + (d < 0 ? -d : 0)) / period;
      out[i] = (loss == 0.0) ? 100.0 : 100.0 - 100.0 / (1.0 + gain / loss);
   }
}

// خروجی: ایندکس اولین مقدار معتبر سیگنال MACD (یا -1)
int CalcMacd(const double &src[], double &macd[], double &signal[], double &hist[])
{
   int n = ArraySize(src);
   ArrayResize(macd, n);
   ArrayInitialize(macd, 0.0);
   ArrayResize(signal, n);
   ArrayInitialize(signal, 0.0);
   ArrayResize(hist, n);
   ArrayInitialize(hist, 0.0);
   if(n < 35) return -1;

   double e12[], e26[];
   CalcEma(src, 12, e12);
   CalcEma(src, 26, e26);
   int first = -1;
   for(int i = 0; i < n; i++)
   {
      if(i >= 25)
      {
         macd[i] = e12[i] - e26[i];
         if(first < 0) first = i;
      }
   }
   if(first < 0) return -1;

   // EMA9 روی مقادیر MACD از ایندکس first
   int m = n - first;
   if(m < 9) return -1;
   double k = 2.0 / 10.0;
   double sum = 0.0;
   for(int j = 0; j < 9; j++) sum += macd[first + j];
   double e = sum / 9.0;
   int sigStart = first + 8;
   signal[sigStart] = e;
   for(int i = sigStart + 1; i < n; i++)
   {
      e = macd[i] * k + e * (1.0 - k);
      signal[i] = e;
   }
   for(int i = sigStart; i < n; i++) hist[i] = macd[i] - signal[i];
   return sigStart;
}

double CalcAtrLast(const MqlRates &rates[], int period)
{
   int n = ArraySize(rates);
   if(n < period + 1) return 0.0;
   double tr[];
   ArrayResize(tr, n - 1);
   for(int i = 1; i < n; i++)
   {
      double h = rates[i].high - rates[i].low;
      double a = MathAbs(rates[i].high - rates[i - 1].close);
      double b = MathAbs(rates[i].low - rates[i - 1].close);
      tr[i - 1] = MathMax(h, MathMax(a, b));
   }
   double atr = 0.0;
   for(int i = 0; i < period; i++) atr += tr[i];
   atr /= period;
   for(int i = period; i < ArraySize(tr); i++) atr = (atr * (period - 1) + tr[i]) / period;
   return atr;
}

//+------------------------------------------------------------------+
//| ارزیابی یک نماد → سیگنال + درصد اطمینان + ATR                        |
//+------------------------------------------------------------------+
bool EvalSymbol(string sym, SigResult &res)
{
   res.side = 0;
   res.confidence = 0;
   res.atr = 0.0;
   res.close = 0.0;
   res.reasons = "";

   if(!SymbolSelect(sym, true)) return false;

   MqlRates r[];
   ArraySetAsSeries(r, false);
   int n = CopyRates(sym, PERIOD_D1, 1, HIST_BARS, r); // کندل بسته‌شده (کندل جاری/نیمه‌کاره حذف می‌شود)
   if(n < 60)
   {
      res.reasons = "کندل روزانهٔ کافی موجود نیست";
      return false;
   }

   double closes[], vols[];
   ArrayResize(closes, n);
   ArrayResize(vols, n);
   for(int i = 0; i < n; i++)
   {
      closes[i] = r[i].close;
      vols[i] = (double)r[i].tick_volume;
   }
   double price = closes[n - 1];

   int bull = 0, bear = 0;
   string why[];
   ArrayResize(why, 0);

   //--- روند: EMA20/50/200
   double e20[], e50[], e200[];
   CalcEma(closes, 20, e20);
   if(n >= 20)
   {
      if(price > e20[n - 1]) { bull += 6; PushReason(why, "قیمت بالای EMA۲۰"); }
      else { bear += 6; PushReason(why, "قیمت زیر EMA۲۰"); }
   }
   if(n >= 50)
   {
      CalcEma(closes, 50, e50);
      if(n >= 20)
      {
         if(e20[n - 1] > e50[n - 1]) { bull += 6; PushReason(why, "EMA۲۰ بالای EMA۵۰"); }
         else { bear += 6; PushReason(why, "EMA۲۰ زیر EMA۵۰"); }
      }
   }
   if(n >= 200)
   {
      CalcEma(closes, 200, e200);
      if(n >= 50)
      {
         if(e50[n - 1] > e200[n - 1]) { bull += 6; PushReason(why, "EMA۵۰ بالای EMA۲۰۰"); }
         else { bear += 6; PushReason(why, "EMA۵۰ زیر EMA۲۰۰"); }
      }
      if(price > e200[n - 1]) { bull += 4; PushReason(why, "قیمت بالای EMA۲۰۰"); }
      else { bear += 4; PushReason(why, "قیمت زیر EMA۲۰۰"); }
   }

   //--- RSI(14)
   double rsiArr[];
   CalcRsi(closes, 14, rsiArr);
   double rsi = rsiArr[n - 1];
   if(rsi < 30) { bull += 10; PushReason(why, "RSI برابر " + Fa1(rsi) + ": اشباع فروش"); }
   else if(rsi > 70) { bear += 10; PushReason(why, "RSI برابر " + Fa1(rsi) + ": اشباع خرید"); }
   else if(rsi >= 55) { bull += 5; PushReason(why, "RSI برابر " + Fa1(rsi) + ": تمایل خریداران"); }
   else if(rsi <= 45) { bear += 5; PushReason(why, "RSI برابر " + Fa1(rsi) + ": تمایل فروشندگان"); }
   else PushReason(why, "RSI برابر " + Fa1(rsi) + ": خنثی");

   //--- MACD(12,26,9)
   double macd[], sig[], hist[];
   int sigStart = CalcMacd(closes, macd, sig, hist);
   if(sigStart >= 0)
   {
      int li = n - 1;
      if(macd[li] > sig[li]) { bull += 8; PushReason(why, "MACD بالای خط سیگنال: مومنتوم صعودی"); }
      else { bear += 8; PushReason(why, "MACD زیر خط سیگنال: مومنتوم نزولی"); }
      if(li - 1 >= sigStart)
      {
         if(hist[li] > hist[li - 1]) { bull += 3; PushReason(why, "هیستوگرام MACD در حال افزایش"); }
         else if(hist[li] < hist[li - 1]) { bear += 3; PushReason(why, "هیستوگرام MACD در حال کاهش"); }
      }
      bool crossUp = false, crossDown = false;
      for(int i = (int)MathMax(sigStart + 1, n - 3); i < n; i++)
      {
         if(i - 1 < sigStart) continue;
         if(macd[i - 1] <= sig[i - 1] && macd[i] > sig[i]) crossUp = true;
         if(macd[i - 1] >= sig[i - 1] && macd[i] < sig[i]) crossDown = true;
      }
      if(crossUp) { bull += 6; PushReason(why, "کراس صعودی MACD در ۳ کندل اخیر"); }
      else if(crossDown) { bear += 6; PushReason(why, "کراس نزولی MACD در ۳ کندل اخیر"); }
   }

   //--- حجم نسبت به میانگین ۳۰ روزه
   double vsum = 0.0;
   int vcnt = 0;
   for(int i = (int)MathMax(0, n - 31); i < n - 1; i++)
   {
      vsum += vols[i];
      vcnt++;
   }
   double avgVol = (vcnt > 0) ? vsum / vcnt : 0.0;
   double volRatio = (avgVol > 0.0) ? vols[n - 1] / avgVol : 0.0;
   if(volRatio >= 1.5)
   {
      bool dayUp = (r[n - 1].close >= r[n - 1].open);
      if(dayUp) { bull += 5; PushReason(why, "حجم " + Fa1(volRatio) + " برابر میانگین ۳۰ روزه همراه با رشد قیمت"); }
      else { bear += 5; PushReason(why, "حجم " + Fa1(volRatio) + " برابر میانگین ۳۰ روزه همراه با افت قیمت"); }
   }
   else if(volRatio > 0.0 && volRatio <= 0.5)
   {
      PushReason(why, "حجم " + Fa1(volRatio) + " برابر میانگین: معاملهٔ کم");
   }

   //--- فاصله از سقف و کف ۳۰ روزه
   int from = (int)MathMax(0, n - 30);
   double hi30 = r[from].high, lo30 = r[from].low;
   for(int i = from + 1; i < n; i++)
   {
      if(r[i].high > hi30) hi30 = r[i].high;
      if(r[i].low < lo30) lo30 = r[i].low;
   }
   double dHigh = (hi30 > 0.0) ? (hi30 - price) / hi30 * 100.0 : 100.0;
   double dLow = (lo30 > 0.0) ? (price - lo30) / lo30 * 100.0 : 100.0;
   if(dHigh <= 2.5) { bull += 5; PushReason(why, "قیمت نزدیک سقف ۳۰ روزه: نزدیک شکست"); }
   else if(dLow <= 5.0) { bear += 5; PushReason(why, "قیمت نزدیک کف ۳۰ روزه: نزدیکی به کف"); }

   //--- تأیید تایم‌فریم ۴ ساعته
   MqlRates h4[];
   ArraySetAsSeries(h4, false);
   int hn = CopyRates(sym, PERIOD_H4, 1, 160, h4);
   if(hn >= 50)
   {
      double hc[];
      ArrayResize(hc, hn);
      for(int i = 0; i < hn; i++) hc[i] = h4[i].close;
      double h20[], h50[];
      CalcEma(hc, 20, h20);
      CalcEma(hc, 50, h50);
      if(hc[hn - 1] > h20[hn - 1] && h20[hn - 1] > h50[hn - 1])
      {
         bull += 8;
         PushReason(why, "تأیید ۴ ساعته: روند صعودی");
      }
      else if(hc[hn - 1] < h20[hn - 1] && h20[hn - 1] < h50[hn - 1])
      {
         bear += 8;
         PushReason(why, "تأیید ۴ ساعته: روند نزولی");
      }
      else
      {
         PushReason(why, "تأیید ۴ ساعته: روند روشن نیست");
      }
   }
   else
   {
      PushReason(why, "کندل ۴ ساعته برای تأیید در دسترس نیست");
   }

   double atr = CalcAtrLast(r, 14);

   int strength = (int)MathMax((double)bull, (double)bear);
   int other = (int)MathMin((double)bull, (double)bear);
   double confD = ((double)strength - (double)other * 0.5) / 60.0 * 100.0;
   int conf = (int)MathRound(confD);
   if(conf < 0) conf = 0;
   if(conf > 100) conf = 100;
   int diff = bull - bear;
   res.side = (MathAbs(diff) < 1) ? 0 : ((diff > 0) ? 1 : -1);
   res.confidence = conf;
   res.atr = atr;
   res.close = price;
   res.reasons = JoinLines(why, "\n");
   return true;
}

//+------------------------------------------------------------------+
//| انتخاب روش اجرای سفارش طبق مشخصات نماد (FOK / IOC / RETURN)          |
//+------------------------------------------------------------------+
void SetFillingFor(string sym)
{
   long fm = SymbolInfoInteger(sym, SYMBOL_FILLING_MODE);
   if((fm & SYMBOL_FILLING_FOK) != 0) gFilling = ORDER_FILLING_FOK;
   else if((fm & SYMBOL_FILLING_IOC) != 0) gFilling = ORDER_FILLING_IOC;
   else gFilling = ORDER_FILLING_RETURN;
}

//+------------------------------------------------------------------+
//| ثبت سفارش limit (بدون نیاز به کتابخانهٔ Trade.mqh)                   |
//+------------------------------------------------------------------+
bool PlaceLimitTicket(string sym, int side, double vol, double price, double sl, double tp, string cmt)
{
   MqlTradeRequest req;
   MqlTradeResult  res;
   ZeroMemory(req);
   ZeroMemory(res);
   req.action       = TRADE_ACTION_PENDING;
   req.symbol       = sym;
   req.type         = (side == 1) ? ORDER_TYPE_BUY_LIMIT : ORDER_TYPE_SELL_LIMIT;
   req.volume       = vol;
   req.price        = price;
   req.sl           = sl;
   req.tp           = tp;
   req.magic        = InpMagic;
   req.deviation    = (ulong)MathMax(1, InpSlippagePoints);
   req.type_filling = gFilling;
   req.type_time    = ORDER_TIME_GTC;
   req.comment      = cmt;
   bool ok = OrderSend(req, res);
   gLastRetcode = res.retcode;
   gLastRetdesc = res.comment;
   gLastOrderTicket = res.order;
   if(!ok) return false;
   return (res.retcode == TRADE_RETCODE_DONE || res.retcode == TRADE_RETCODE_PLACED || res.retcode == TRADE_RETCODE_DONE_PARTIAL);
}

bool DeleteTicket(ulong ticket)
{
   MqlTradeRequest req;
   MqlTradeResult  res;
   ZeroMemory(req);
   ZeroMemory(res);
   req.action = TRADE_ACTION_REMOVE;
   req.order  = ticket;
   bool ok = OrderSend(req, res);
   return ok && (res.retcode == TRADE_RETCODE_DONE || res.retcode == TRADE_RETCODE_PLACED);
}

//+------------------------------------------------------------------+
//| اسپرد لحظه‌ای (bid/ask واقعی)                                      |
//+------------------------------------------------------------------+
bool GetSpread(string sym, double &bid, double &ask, double &spreadPct, double fallbackClose)
{
   MqlTick tk;
   if(SymbolInfoTick(sym, tk) && tk.bid > 0.0 && tk.ask > 0.0 && tk.ask >= tk.bid)
   {
      bid = tk.bid;
      ask = tk.ask;
      double mid = (bid + ask) / 2.0;
      spreadPct = (ask - bid) / mid * 100.0;
      return true;
   }
   if(fallbackClose > 0.0)
   {
      long sp = SymbolInfoInteger(sym, SYMBOL_SPREAD);
      if(sp >= 0)
      {
         bid = fallbackClose;
         ask = fallbackClose + (double)sp * _Point;
         double mid = (bid + ask) / 2.0;
         if(mid > 0.0 && ask >= bid)
         {
            spreadPct = (ask - bid) / mid * 100.0;
            return true;
         }
      }
   }
   return false;
}

//+------------------------------------------------------------------+
//| شمارش‌ها: پوزیشن باز، سفارش در انتظار، معاملات امروز، سود/زیان امروز   |
//+------------------------------------------------------------------+
int CountOpenPositions()
{
   int cnt = 0;
   int total = PositionsTotal();
   for(int i = 0; i < total; i++)
   {
      if(PositionGetTicket(i) == 0) continue;
      if(PositionGetInteger(POSITION_MAGIC) != InpMagic) continue;
      cnt++;
   }
   return cnt;
}

int CountPendingOrders()
{
   int cnt = 0;
   int total = OrdersTotal();
   for(int i = 0; i < total; i++)
   {
      if(OrderGetTicket(i) == 0) continue;
      if(OrderGetInteger(ORDER_MAGIC) != InpMagic) continue;
      cnt++;
   }
   return cnt;
}

bool HasExposure(string sym)
{
   int total = PositionsTotal();
   for(int i = 0; i < total; i++)
   {
      if(PositionGetTicket(i) == 0) continue;
      if(PositionGetInteger(POSITION_MAGIC) != InpMagic) continue;
      if(PositionGetString(POSITION_SYMBOL) == sym) return true;
   }
   total = OrdersTotal();
   for(int i = 0; i < total; i++)
   {
      if(OrderGetTicket(i) == 0) continue;
      if(OrderGetInteger(ORDER_MAGIC) != InpMagic) continue;
      if(OrderGetString(ORDER_SYMBOL) == sym) return true;
   }
   return false;
}

bool TodayStart(datetime &from)
{
   MqlDateTime dt;
   TimeToStruct(TimeTradeServer(), dt);
   dt.hour = 0;
   dt.min = 0;
   dt.sec = 0;
   from = StructToTime(dt);
   return true;
}

double RealizedToday()
{
   datetime from;
   TodayStart(from);
   datetime to = TimeTradeServer() + 60;
   if(!HistorySelect(from, to)) return 0.0;
   int total = HistoryDealsTotal();
   double sum = 0.0;
   for(int i = 0; i < total; i++)
   {
      ulong tk = HistoryDealGetTicket(i);
      if(tk == 0) continue;
      if(HistoryDealGetInteger(tk, DEAL_MAGIC) != InpMagic) continue;
      sum += HistoryDealGetDouble(tk, DEAL_PROFIT) + HistoryDealGetDouble(tk, DEAL_COMMISSION) + HistoryDealGetDouble(tk, DEAL_SWAP);
   }
   return sum;
}

int TradesTodayCount()
{
   datetime from;
   TodayStart(from);
   datetime to = TimeTradeServer() + 60;
   if(!HistorySelect(from, to)) return 0;
   int total = HistoryDealsTotal();
   int cnt = 0;
   for(int i = 0; i < total; i++)
   {
      ulong tk = HistoryDealGetTicket(i);
      if(tk == 0) continue;
      if(HistoryDealGetInteger(tk, DEAL_MAGIC) != InpMagic) continue;
      if((ENUM_DEAL_ENTRY)HistoryDealGetInteger(tk, DEAL_ENTRY) == DEAL_ENTRY_IN) cnt++;
   }
   return cnt;
}

//+------------------------------------------------------------------+
//| محاسبهٔ حجم بر اساس ریسک موجودی + بررسی حاشیه (بدون اهرم اضافه)       |
//+------------------------------------------------------------------+
double CalcVolume(string sym, int side, double entry, double slDist, double balance, double freeMargin)
{
   if(entry <= 0.0 || slDist <= 0.0 || balance <= 0.0) return 0.0;
   double risk = balance * InpRiskPct / 100.0;
   double tickVal = SymbolInfoDouble(sym, SYMBOL_TRADE_TICK_VALUE);
   double tickSize = SymbolInfoDouble(sym, SYMBOL_TRADE_TICK_SIZE);
   if(tickVal <= 0.0 || tickSize <= 0.0) return 0.0;
   double lossPerLot = (slDist / tickSize) * tickVal;
   if(lossPerLot <= 0.0) return 0.0;
   double vol = risk / lossPerLot;
   double step = SymbolInfoDouble(sym, SYMBOL_VOLUME_STEP);
   double vmin = SymbolInfoDouble(sym, SYMBOL_VOLUME_MIN);
   double vmax = SymbolInfoDouble(sym, SYMBOL_VOLUME_MAX);
   if(step <= 0.0) step = 0.01;
   vol = MathFloor(vol / step + 1e-9) * step;
   if(vol > vmax && vmax > 0.0) vol = MathFloor(vmax / step + 1e-9) * step;
   if(vol <= 0.0) return 0.0;

   // حاشیهٔ لازم نباید از ۹۸٪ موجودی آزاد بیشتر شود (بدون اهرم اضافه)
   double margin = 0.0;
   ENUM_ORDER_TYPE ot = (side == 1) ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
   if(OrderCalcMargin(ot, sym, vol, entry, margin) && margin > 0.0 && freeMargin > 0.0)
   {
      double cap = freeMargin * 0.98;
      if(margin > cap)
      {
         vol = MathFloor(vol * (cap / margin) / step + 1e-9) * step;
      }
   }
   if(vol < vmin) return 0.0;
   return vol;
}

int VolumeDigits(string sym)
{
   double step = SymbolInfoDouble(sym, SYMBOL_VOLUME_STEP);
   if(step <= 0.0) return 2;
   int d = 0;
   double s = step;
   while(d < 8 && MathAbs(s - MathRound(s)) > 1e-9)
   {
      s *= 10.0;
      d++;
   }
   return d;
}

//+------------------------------------------------------------------+
//| توقف اضطراری: لغو سفارش‌های ورود در انتظار (SL/TP پوزیشن‌ها می‌ماند)  |
//+------------------------------------------------------------------+
int CancelAllPending()
{
   int cnt = 0;
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      ulong tk = OrderGetTicket(i);
      if(tk == 0) continue;
      if(OrderGetInteger(ORDER_MAGIC) != InpMagic) continue;
      ENUM_ORDER_TYPE ot = (ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE);
      if(ot != ORDER_TYPE_BUY_LIMIT && ot != ORDER_TYPE_SELL_LIMIT) continue;
      if(DeleteTicket(tk)) cnt++;
   }
   return cnt;
}

//+------------------------------------------------------------------+
//| پنل روی چارت                                                     |
//+------------------------------------------------------------------+
void CreatePanel()
{
   if(!InpShowPanel) return;
   if(ObjectFind(0, LBL_INFO) < 0)
   {
      ObjectCreate(0, LBL_INFO, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, LBL_INFO, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, LBL_INFO, OBJPROP_XDISTANCE, 10);
      ObjectSetInteger(0, LBL_INFO, OBJPROP_YDISTANCE, 22);
      ObjectSetInteger(0, LBL_INFO, OBJPROP_FONTSIZE, 9);
      ObjectSetInteger(0, LBL_INFO, OBJPROP_COLOR, clrGold);
      ObjectSetString(0, LBL_INFO, OBJPROP_FONT, "Tahoma");
      ObjectSetString(0, LBL_INFO, OBJPROP_TEXT, "VahidBot");
   }
   if(ObjectFind(0, BTN_STOP) < 0)
   {
      ObjectCreate(0, BTN_STOP, OBJ_BUTTON, 0, 0, 0);
      ObjectSetInteger(0, BTN_STOP, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, BTN_STOP, OBJPROP_XDISTANCE, 10);
      ObjectSetInteger(0, BTN_STOP, OBJPROP_YDISTANCE, 42);
      ObjectSetInteger(0, BTN_STOP, OBJPROP_XSIZE, 150);
      ObjectSetInteger(0, BTN_STOP, OBJPROP_YSIZE, 28);
      ObjectSetInteger(0, BTN_STOP, OBJPROP_FONTSIZE, 9);
      ObjectSetString(0, BTN_STOP, OBJPROP_FONT, "Tahoma");
      ObjectSetInteger(0, BTN_STOP, OBJPROP_BGCOLOR, clrFireBrick);
      ObjectSetInteger(0, BTN_STOP, OBJPROP_COLOR, clrWhite);
   }
   if(ObjectFind(0, BTN_RUN) < 0)
   {
      ObjectCreate(0, BTN_RUN, OBJ_BUTTON, 0, 0, 0);
      ObjectSetInteger(0, BTN_RUN, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, BTN_RUN, OBJPROP_XDISTANCE, 10);
      ObjectSetInteger(0, BTN_RUN, OBJPROP_YDISTANCE, 74);
      ObjectSetInteger(0, BTN_RUN, OBJPROP_XSIZE, 150);
      ObjectSetInteger(0, BTN_RUN, OBJPROP_YSIZE, 28);
      ObjectSetInteger(0, BTN_RUN, OBJPROP_FONTSIZE, 9);
      ObjectSetString(0, BTN_RUN, OBJPROP_FONT, "Tahoma");
      ObjectSetInteger(0, BTN_RUN, OBJPROP_BGCOLOR, clrSeaGreen);
      ObjectSetInteger(0, BTN_RUN, OBJPROP_COLOR, clrWhite);
      ObjectSetString(0, BTN_RUN, OBJPROP_TEXT, "اجرای بررسی روزانه");
      ObjectSetString(0, BTN_RUN, OBJPROP_TOOLTIP, "اجرای فوری بررسی روزانه روی همهٔ نمادهای فهرست");
   }
   UpdatePanel();
}

void UpdatePanel()
{
   if(!InpShowPanel) return;
   string stopTxt = gEmergencyStop ? "خاموش کردن توقف" : "توقف اضطراری";
   ObjectSetString(0, BTN_STOP, OBJPROP_TEXT, stopTxt);
   ObjectSetString(0, BTN_STOP, OBJPROP_TOOLTIP, gEmergencyStop ? "توقف اضطراری روشن است؛ برای ادامه کلیک کنید" : "لغو سفارش‌های ورود در انتظار و توقف بررسی خودکار");
   double last = GlobalVariableCheck(GV_LASTDAY) ? GlobalVariableGet(GV_LASTDAY) : 0;
   string lastTxt = (last > 0) ? LastRunText((int)last) : "هنوز اجرا نشده";
   string info = "VahidBot | " + (InpDryRun ? "آزمون خشک" : "واقعی") +
                 " | آخرین اجرا: " + lastTxt +
                 " | باز: " + IntegerToString(CountOpenPositions()) +
                 " | در انتظار: " + IntegerToString(CountPendingOrders()) +
                 (gEmergencyStop ? " | توقف اضطراری روشن" : "");
   ObjectSetString(0, LBL_INFO, OBJPROP_TEXT, info);
   ChartRedraw();
}

string LastRunText(int key)
{
   int y = key / 10000;
   int m = (key / 100) % 100;
   int d = key % 100;
   return FaDigits(IntegerToString(d)) + "/" + FaDigits(IntegerToString(m)) + "/" + FaDigits(IntegerToString(y));
}

//+------------------------------------------------------------------+
//| گزارش                                                            |
//+------------------------------------------------------------------+
void WriteReportFile(int today, const string &lines[])
{
   if(!InpSaveReportFile) return;
   string name = StringFormat("VahidBot\\Report_%d.txt", today);
   int h = FileOpen(name, FILE_WRITE|FILE_TXT|FILE_UNICODE);
   if(h == INVALID_HANDLE)
   {
      PrintFormat("نوشتن گزارش نشد: خطای %d", GetLastError());
      return;
   }
   int n = ArraySize(lines);
   for(int i = 0; i < n; i++) FileWriteString(h, lines[i] + "\r\n");
   FileClose(h);
   PrintFormat("گزارش ذخیره شد: MQL5/Files/%s", name);
}

void SendReportEmail(const string &lines[])
{
   if(!InpSendEmail) return;
   string body = JoinLines(lines, "\r\n");
   double last = GlobalVariableCheck(GV_LASTDAY) ? GlobalVariableGet(GV_LASTDAY) : 0;
   string subj = "گزارش روزانهٔ بات متاتریدر ۵ — " + FaDate(TimeTradeServer());
   if(!SendMail(subj, body)) PrintFormat("ارسال ایمیل نشد: خطای %d (تنظیم ایمیل در ابزارها ← تنظیمات ← ایمیل)", GetLastError());
   else Print("ایمیل گزارش ارسال شد");
}

//+------------------------------------------------------------------+
//| بررسی روزانه                                                      |
//+------------------------------------------------------------------+
void RunDailyCheck(bool manual)
{
   int today = TodayKey();
   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   double freeMargin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
   string ccy = AccountInfoString(ACCOUNT_CURRENCY);

   double balStart = 0.0;
   if(GlobalVariableCheck(GV_BALDAY) && (int)GlobalVariableGet(GV_BALDAY) == today)
   {
      balStart = GlobalVariableGet(GV_BALVAL);
   }
   else
   {
      balStart = balance;
      GlobalVariableSet(GV_BALDAY, (double)today);
      GlobalVariableSet(GV_BALVAL, balance);
   }

   bool canTrade = (TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) != 0) &&
                   (AccountInfoInteger(ACCOUNT_TRADE_ALLOWED) != 0) &&
                   (MQLInfoInteger(MQL_TRADE_ALLOWED) != 0);

   string rl[];
   ArrayResize(rl, 0);
   AddLine(rl, "گزارش روزانهٔ بات متاتریدر ۵ — " + FaDate(TimeTradeServer()) + " ساعت " + FaClock(TimeTradeServer()));
   AddLine(rl, "بروکر: " + AccountInfoString(ACCOUNT_COMPANY) + " · حساب: " + IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN)) + " · سرور: " + AccountInfoString(ACCOUNT_SERVER));
   AddLine(rl, "حالت: " + (InpDryRun ? "آزمون خشک (سفارش واقعی ثبت نشد)" : "واقعی") + (canTrade ? "" : " · اجازهٔ معامله در متاتریدر روشن نیست (Algo Trading)"));
   AddLine(rl, "موجودی: " + FaMoney(balance) + " " + ccy + " · موجودی ابتدای روز: " + FaMoney(balStart));
   AddLine(rl, "");
   AddLine(rl, "— تصمیم‌ها —");

   int checked = 0, placedCount = 0, skipped = 0;
   double realized = RealizedToday();
   bool lossHit = (balStart > 0.0) && ((-realized) / balStart * 100.0 >= InpMaxDailyLossPct);

   int symbolsTotal = gSymbolCount;
   for(int si = 0; si < symbolsTotal; si++)
   {
      string sym = gSymbols[si];
      checked++;

      SigResult ev;
      if(!EvalSymbol(sym, ev))
      {
         skipped++;
         string line = "- " + sym + ": رد شد | " + ev.reasons;
         AddLine(rl, line);
         Print(line);
         continue;
      }

      string sigName = (ev.side == 1) ? "خرید" : ((ev.side == -1) ? "فروش" : "صبر");
      string skipReason = "";

      if(ev.side == 0) skipReason = "سیگنال روشن نیست";
      else if(ev.confidence < InpMinConfidence)
         skipReason = "اطمینان " + IntegerToString(ev.confidence) + "٪ کمتر از حداقل " + IntegerToString(InpMinConfidence) + "٪ است";
      else if(!(ev.atr > 0.0)) skipReason = "ATR محاسبه نشد";

      double bid = 0.0, ask = 0.0, spreadPct = 0.0;
      if(skipReason == "")
      {
         if(!GetSpread(sym, bid, ask, spreadPct, ev.close))
            skipReason = "قیمت خرید/فروش (bid/ask) در دسترس نیست";
         else if(spreadPct > InpMaxSpreadPct)
            skipReason = "اسپرد " + Fa1(spreadPct) + "٪ بیشتر از حد مجاز " + Fa1(InpMaxSpreadPct) + "٪ است";
      }

      int tradesSoFar = TradesTodayCount() + placedCount;
      if(skipReason == "" && tradesSoFar >= InpMaxTradesPerDay)
         skipReason = "به سقف معاملات روزانه (" + IntegerToString(InpMaxTradesPerDay) + ") رسیدیم";
      if(skipReason == "" && CountOpenPositions() >= InpMaxOpenTrades)
         skipReason = "به سقف پوزیشن باز هم‌زمان (" + IntegerToString(InpMaxOpenTrades) + ") رسیدیم";
      if(skipReason == "" && lossHit)
         skipReason = "حد ضرر روزانه فعال شد (سود/زیان محقق‌شده " + FaMoney(realized) + ")";
      if(skipReason == "" && HasExposure(sym))
         skipReason = "پوزیشن باز یا سفارش در انتظار برای این نماد از قبل هست";

      int stopsPts = (int)SymbolInfoInteger(sym, SYMBOL_TRADE_STOPS_LEVEL);
      double stopDist = (double)stopsPts * _Point;
      double atrDist = MathMax(ev.atr, stopDist);
      int digits = (int)SymbolInfoInteger(sym, SYMBOL_DIGITS);

      double entry = 0.0, sl = 0.0, tp = 0.0, tpPct = 0.0, roundTrip = 0.0, costRatio = 0.0, vol = 0.0;
      if(skipReason == "")
      {
         if(ev.side == 1)
         {
            entry = bid;
            if(ask - entry < stopDist) entry = ask - stopDist;
            sl = entry - atrDist;
            tp = entry + 2.0 * atrDist;
         }
         else
         {
            entry = ask;
            if(entry - bid < stopDist) entry = bid + stopDist;
            sl = entry + atrDist;
            tp = entry - 2.0 * atrDist;
         }
         entry = NormalizeDouble(entry, digits);
         sl = NormalizeDouble(sl, digits);
         tp = NormalizeDouble(tp, digits);

         if(entry <= 0.0 || sl <= 0.0 || tp <= 0.0) skipReason = "قیمت ورود/حد ضرر/هدف نامعتبر شد";
         else
         {
            tpPct = MathAbs(tp - entry) / entry * 100.0;
            roundTrip = spreadPct + 2.0 * InpFeePct;
            costRatio = (roundTrip > 0.0) ? tpPct / roundTrip : 999.0;
            if(costRatio < InpMinCostRatio)
               skipReason = "نسبت سود هدف به هزینه " + Fa1(costRatio) + " کمتر از " + Fa1(InpMinCostRatio) +
                            " است (سود هدف " + Fa1(tpPct) + "٪، اسپرد " + Fa1(spreadPct) + "٪ + کارمزد " + Fa1(2.0 * InpFeePct) + "٪)";
         }
      }

      if(skipReason == "")
      {
         vol = CalcVolume(sym, ev.side, entry, MathAbs(entry - sl), balance, freeMargin);
         if(!(vol > 0.0)) skipReason = "حجم محاسبه‌شده صفر شد (ریسک، موجودی یا گام حجم را بررسی کنید)";
      }

      string common = "اطمینان " + IntegerToString(ev.confidence) + "٪ | اسپرد " + FaPercent(spreadPct) +
                      " | سود/هزینه " + Fa1(costRatio) + "×";
      string line = "";

      if(skipReason != "")
      {
         skipped++;
         line = "- " + sym + ": " + sigName + " | " + common + " | رد شد\n  " + skipReason + "\n  دلایل: " +
                StringSubstr(ev.reasons, 0, 260);
         AddLine(rl, line);
         Print(line);
         continue;
      }

      if(InpDryRun || !canTrade)
      {
         placedCount++;
         string whyDry = InpDryRun ? "آزمون خشک" : "اجازهٔ معامله روشن نیست";
         line = "- " + sym + ": " + sigName + " | " + common + " | " + whyDry + ": سفارش limit در " +
                DoubleToString(entry, digits) + "، حد ضرر " + DoubleToString(sl, digits) +
                "، هدف " + DoubleToString(tp, digits) + "، حجم " + DoubleToString(vol, VolumeDigits(sym));
         AddLine(rl, line);
         Print(line);
         continue;
      }

      SetFillingFor(sym);
      string cmt = "";
      if(ev.side == 1) cmt = "VahidBot B " + IntegerToString(ev.confidence);
      else cmt = "VahidBot S " + IntegerToString(ev.confidence);
      bool ok = PlaceLimitTicket(sym, ev.side, vol, entry, sl, tp, cmt);
      uint rc = gLastRetcode;
      if(ok)
      {
         placedCount++;
         line = "- " + sym + ": " + sigName + " | " + common + " | سفارش limit ثبت شد (شناسه " +
                IntegerToString((long)gLastOrderTicket) + "): ورود " + DoubleToString(entry, digits) +
                "، حد ضرر " + DoubleToString(sl, digits) + "، هدف " + DoubleToString(tp, digits) +
                "، حجم " + DoubleToString(vol, VolumeDigits(sym));
         AddLine(rl, line);
         Print(line);
      }
      else
      {
         skipped++;
         line = "- " + sym + ": " + sigName + " | " + common + " | ثبت سفارش ناموفق: " +
                gLastRetdesc + " (کد " + IntegerToString((int)rc) + ")";
         AddLine(rl, line);
         Print(line);
      }
   }

   AddLine(rl, "");
   double realizedNow = RealizedToday();
   AddLine(rl, "جمع‌بندی: " + IntegerToString(checked) + " نماد بررسی شد، " + IntegerToString(placedCount) +
                " معامله ثبت شد، " + IntegerToString(skipped) + " رد شد");
   AddLine(rl, "سود/زیان محقق‌شدهٔ امروز: " + FaMoney(realizedNow) + " " + ccy +
                " · پوزیشن باز: " + IntegerToString(CountOpenPositions()) +
                " · سفارش در انتظار: " + IntegerToString(CountPendingOrders()));
   AddLine(rl, "");
   AddLine(rl, "این گزارش خودکار و فقط برای اطلاع شماست؛ توصیهٔ سرمایه‌گذاری نیست و مسئولیت معاملات با خودتان است.");

   string full = JoinLines(rl, "\r\n");
   Print(full);
   WriteReportFile(today, rl);
   SendReportEmail(rl);

   if(placedCount > 0)
   {
      string msg = "VahidBot: " + IntegerToString(placedCount) + " سفارش limit ثبت شد (" +
                   (InpDryRun ? "آزمون خشک" : "واقعی") + ")";
      if(InpAlertOnTrade) Alert(msg);
      if(InpSendPush) SendNotification(msg);
   }

   GlobalVariableSet(GV_LASTDAY, (double)today);
   gLastInfo = "آخرین اجرا: " + FaClock(TimeTradeServer()) + " · " + IntegerToString(placedCount) + " معامله";
   UpdatePanel();
}

int TodayKey()
{
   MqlDateTime dt;
   TimeToStruct(TimeTradeServer(), dt);
   return dt.year * 10000 + dt.mon * 100 + dt.day;
}

//+------------------------------------------------------------------+
//| لغو سفارش‌های limit پرنشدهٔ قدیمی                                  |
//+------------------------------------------------------------------+
void ExpireOldOrders()
{
   if(InpOrderExpireHours <= 0) return;
   datetime now = TimeTradeServer();
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      ulong tk = OrderGetTicket(i);
      if(tk == 0) continue;
      if(OrderGetInteger(ORDER_MAGIC) != InpMagic) continue;
      ENUM_ORDER_TYPE ot = (ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE);
      if(ot != ORDER_TYPE_BUY_LIMIT && ot != ORDER_TYPE_SELL_LIMIT) continue;
      datetime setup = (datetime)OrderGetInteger(ORDER_TIME_SETUP);
      if(now - setup >= (datetime)InpOrderExpireHours * 3600)
      {
         string sym = OrderGetString(ORDER_SYMBOL);
         if(DeleteTicket(tk))
            PrintFormat("سفارش limit پرنشدهٔ %s پس از %d ساعت لغو شد", sym, InpOrderExpireHours);
      }
   }
}

//+------------------------------------------------------------------+
//| رویدادهای چارت: دکمهٔ توقف اضطراری                                   |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
{
   if(id == CHARTEVENT_OBJECT_CLICK && sparam == BTN_RUN)
   {
      ObjectSetInteger(0, BTN_RUN, OBJPROP_STATE, false);
      if(gEmergencyStop)
      {
         Alert("VahidBot: توقف اضطراری روشن است؛ برای اجرا اول آن را خاموش کنید");
         return;
      }
      if(!TerminalInfoInteger(TERMINAL_TRADE_ALLOWED))
         Print("توجه: اجازهٔ معامله در متاتریدر روشن نیست (Algo Trading)؛ تصمیم‌ها فقط ثبت می‌شوند");
      Print("اجرای بررسی روزانه به‌صورت دستی شروع شد");
      RunDailyCheck(true);
      return;
   }
   if(id == CHARTEVENT_OBJECT_CLICK && sparam == BTN_STOP)
   {
      ObjectSetInteger(0, BTN_STOP, OBJPROP_STATE, false);
      if(gEmergencyStop)
      {
         gEmergencyStop = false;
         GlobalVariableSet(GV_STOP, 0.0);
         Print("توقف اضطراری خاموش شد");
      }
      else
      {
         gEmergencyStop = true;
         GlobalVariableSet(GV_STOP, 1.0);
         int c = CancelAllPending();
         PrintFormat("توقف اضطراری فعال شد · %d سفارش ورود در انتظار لغو شد", c);
         string msg = "VahidBot: توقف اضطراری فعال شد · " + IntegerToString(c) + " سفارش لغو شد";
         if(InpAlertOnTrade) Alert(msg);
         if(InpSendPush) SendNotification(msg);
      }
      UpdatePanel();
   }
}

//+------------------------------------------------------------------+
//| OnInit / OnDeinit / OnTimer                                       |
//+------------------------------------------------------------------+
int OnInit()
{
   gAutoTime = TrimStr(InpAutoTime);
   if(StringLen(gAutoTime) == 4 && StringGetCharacter(gAutoTime, 1) == ':') gAutoTime = "0" + gAutoTime;
   if(StringLen(gAutoTime) != 5 || StringGetCharacter(gAutoTime, 2) != ':') gAutoTime = "09:30";

   gEmergencyStop = (GlobalVariableCheck(GV_STOP) && GlobalVariableGet(GV_STOP) > 0.5);

   gSymbolCount = 0;
   ArrayResize(gSymbols, 0);

   string parts[];
   if(StringLen(InpSymbols) > 0)
   {
      int cnt = StringSplit(InpSymbols, ',', parts);
      for(int i = 0; i < cnt; i++)
      {
         string s = TrimStr(parts[i]);
         if(s == "") continue;
         AddSymbolUnique(s);
      }
   }
   if(InpUseChartSymbol) AddSymbolUnique(_Symbol);

   if(InpSaveReportFile) FolderCreate("VahidBot");
   if(InpShowPanel) CreatePanel();

   EventSetTimer(5);

   PrintFormat("VahidBot راه افتاد · %d نماد · حالت: %s · توقف اضطراری: %s",
               gSymbolCount, InpDryRun ? "آزمون خشک" : "واقعی", gEmergencyStop ? "روشن" : "خاموش");
   if(gSymbolCount == 0) Print("هیچ نمادی پیدا نشد — نام دقیق نمادها را از Market Watch در ورودی فهرست نمادها بگذارید");

   return(INIT_SUCCEEDED);
}

void AddSymbolUnique(string s)
{
   for(int i = 0; i < gSymbolCount; i++)
      if(gSymbols[i] == s) return;
   if(!SymbolSelect(s, true))
   {
      PrintFormat("نماد %s پیدا نشد — نام دقیق آن را از Market Watch بردارید", s);
      return;
   }
   ArrayResize(gSymbols, gSymbolCount + 1);
   gSymbols[gSymbolCount] = s;
   gSymbolCount++;
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   ObjectsDeleteAll(0, "VahidBot");
   ChartRedraw();
}

void OnTick()
{
   // کار اصلی با تایمر انجام می‌شود؛ اینجا فقط اگر خواستید چیز اضافه‌ای اجرا شود
}

void OnTimer()
{
   UpdatePanel();
   if(gEmergencyStop) return;

   ExpireOldOrders();

   if(!InpAutoRun) return;

   MqlDateTime dt;
   TimeToStruct(TimeTradeServer(), dt);
   string hhmm = StringFormat("%02d:%02d", dt.hour, dt.min);
   if(hhmm < gAutoTime) return;

   int today = TodayKey();
   double last = GlobalVariableCheck(GV_LASTDAY) ? GlobalVariableGet(GV_LASTDAY) : 0;
   if((int)last == today) return; // امروز قبلاً اجرا شده

   RunDailyCheck(false);
}
//+------------------------------------------------------------------+
