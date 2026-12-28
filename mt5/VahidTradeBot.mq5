//+------------------------------------------------------------------+
//|                                               VahidTradeBot.mq5  |
//|   پلتفرم معامله — بات متاتریدر ۵ (نسخهٔ ۱.۶۰)                       |
//|   اسکالپ ۵ دقیقه‌ای + اسمارت مانی + یادگیری از معاملات و اخبار زنده  |
//+------------------------------------------------------------------+
#property copyright "Vahid"
#property link      "https://vahid1426.github.io/vahid-estate/trade.html"
#property version   "1.60"
#property description "بات معامله متاتریدر ۵: اسکالپ ۵ دقیقه، اسمارت مانی (ساختار بازار/OB/FVG)، یادگیری از نتیجهٔ معاملات، فیلتر اخبار تقویم اقتصادی و شاخص ترس و طمع، هدف سود روزانه با جبران ضرر و گزارش پایان سشن."

enum ENUM_SYMBOL_MODE
{
   SYM_MODE_MARKET_WATCH = 0,   // همهٔ نمادهای Market Watch
   SYM_MODE_MANUAL       = 1    // فهرست دستی نمادها
};

//+------------------------------------------------------------------+
//| ورودی‌ها                                                          |
//+------------------------------------------------------------------+
input group "عمومی"
input ENUM_SYMBOL_MODE InpSymbolMode   = SYM_MODE_MARKET_WATCH; // منبع نمادها
input string   InpSymbols             = "EURUSD,XAUUSD"; // فهرست دستی نمادها (فقط حالت فهرست دستی)
input int      InpMaxSymbols          = 40;        // حداکثر تعداد نماد برای بررسی
input bool     InpUseChartSymbol      = true;      // نماد چارت هم بررسی شود
input int      InpMagic               = 1426;      // Magic number
input int      InpSlippagePoints      = 20;        // لغزش مجاز (point)
input bool     InpDryRun              = false;     // آزمون خشک (سفارش واقعی ثبت نشود)
input bool     InpShowPanel           = true;      // پنل و دکمه‌ها روی چارت

input group "سشن نیویورک (خودکار — به وقت نیویورک)"
input bool     InpUseSession          = true;      // فقط در سشن نیویورک ترید شود
input string   InpNyStart             = "08:00";   // شروع سشن نیویورک (به وقت نیویورک)
input string   InpNyEnd               = "17:00";   // پایان سشن نیویورک (به وقت نیویورک)
input int      InpScanEveryMin        = 2;         // هر چند دقیقه بررسی شود (اسکالپ: ۲ دقیقه)

input group "سیگنال، اسپرد و ورود کوتاه‌مدت"
input int      InpMinConfidence       = 60;        // حداقل اطمینان (٪)
input double   InpMinCostRatio        = 5.0;       // حداقل نسبت سود هدف به هزینه
input double   InpMaxSpreadPct         = 0.10;      // حداکثر اسپرد مجاز (٪)
input double   InpFeePct               = 0.0;       // کارمزد هر طرف (٪) — فارکس معمولاً ۰
input ENUM_TIMEFRAMES InpEntryTf      = PERIOD_M5; // تایم‌فریم ورود (۵ دقیقه — اسکالپ)
input double   InpSlAtrMult           = 2.0;       // فاصلهٔ حد ضرر = این ضریب × ATR تایم‌فریم ورود
input double   InpTpRR               = 1.0;       // هدف = این ضریب × فاصلهٔ حد ضرر (۱ = برد و باخت برابر → نرخ برد ۵۰٪)
input bool     InpRequireEntryConfirm = true;      // روند تایم‌فریم ورود هم‌جهت سیگنال باشد
input double   InpTargetWinRatePct    = 50.0;      // نرخ برد هدف روزانه (٪)
input int      InpWinRateMinTrades    = 4;         // حداقل معاملهٔ بسته‌شدهٔ امروز برای سنجش نرخ برد
input int      InpWinRateBoostPct     = 10;        // اگر نرخ برد امروز از هدف کمتر شد، حداقل اطمینان این‌قدر بالا برود

input group "اسمارت مانی (Order Block / FVG / ساختار بازار)"
input bool     InpUseSmc              = true;      // تحلیل اسمارت مانی در تصمیم ورود استفاده شود
input ENUM_TIMEFRAMES InpSmcTf        = PERIOD_M15; // تایم‌فریم تحلیل ساختار، اوردربلاک و FVG
input bool     InpSmcRequireBias      = true;      // ورود خلاف جهت ساختار بازار رد شود
input bool     InpSmcNeedZone         = false;     // فقط وقتی قیمت داخل اوردربلاک یا FVG باشد

input group "یادگیری از معاملات (Self-learning)"
input bool     InpUseLearning         = true;      // یادگیری از نتیجهٔ معاملات و تنظیم اطمینان
input double   InpLearnMaxAdj         = 12.0;      // حداکثر تغییر اطمینان با یادگیری (٪)
input int      InpLearnMinSamples     = 4;         // حداقل نمونه در هر زمینه برای اعمال یادگیری
input double   InpLearnStrength       = 1.0;       // شدت اثر یادگیری (۰٫۵ ملایم، ۲ قوی)

input group "تحلیل لحظه‌ای از اینترنت (اخبار و احساسات بازار)"
input bool     InpUseCalendar         = true;      // فیلتر اخبار مهم تقویم اقتصادی متاتریدر
input int      InpNewsAvoidMin        = 15;        // چند دقیقه قبل و بعد از خبر مهم معامله نشود
input bool     InpUseWebSentiment     = false;     // شاخص ترس و طمع (نیاز به اجازهٔ WebRequest در متاتریدر)
input string   InpFngUrl              = "https://api.alternative.me/fng/?limit=1&format=json"; // آدرس شاخص ترس و طمع
input int      InpFngExtremeLow       = 20;        // زیر این عدد: ترس شدید (خرید ترجیح دارد)
input int      InpFngExtremeHigh      = 80;        // بالای این عدد: طمع شدید (فروش ترجیح دارد)

input group "هدف سود روزانه و ریسک"
input double   InpDailyTargetPct       = 1.0;       // هدف سود روزانه (٪ موجودی)
input double   InpAvgBoostPct          = 10.0;      // هدف روزانه چند ٪ بالاتر از میانگین ۷ روز اخیر
input double   InpRiskPct              = 0.25;      // ریسک پایهٔ هر معامله (٪ موجودی)
input double   InpRecoveryMaxMult      = 2.5;       // حداکثر ضریب ریسک در جبران ضرر
input int      InpMaxOpenTrades        = 2;         // حداکثر پوزیشن باز و در انتظار هم‌زمان
input int      InpMaxTradesPerDay      = 30;        // حداکثر معامله در روز (اسکالپ: چندین بار)
input double   InpMaxDailyLossPct      = 3.0;       // حداکثر ضرر روزانه (٪ موجودی)
input int      InpOrderExpireMin      = 5;         // لغو سفارش limit پرنشده پس از چند دقیقه

input group "گزارش"
input bool     InpSaveReportFile      = true;      // ذخیرهٔ گزارش‌ها در MQL5\Files\VahidBot
input bool     InpSendEmail           = false;     // ارسال گزارش پایان سشن با SendMail (تنظیم ایمیل متاتریدر)
input bool     InpSendPush            = false;     // اعلان موبایل با SendNotification
input bool     InpAlertOnTrade        = true;      // هشدار روی چارت هنگام معامله
input bool     InpSelfTest            = true;      // خودآزمون منطق در شروع

//+------------------------------------------------------------------+
//| ثابت‌ها                                                          |
//+------------------------------------------------------------------+
#define BOT_VERSION    "1.60"
#define BTN_STOP       "VahidBot_StopBtn"
#define BTN_RUN        "VahidBot_RunBtn"
#define LBL_INFO1      "VahidBot_Info1"
#define LBL_INFO2      "VahidBot_Info2"
#define LBL_INFO3      "VahidBot_Info3"
#define GV_LASTDAY     "VahidBot_LastScanDay"
#define GV_RAPDAY      "VahidBot_ReportDay"
#define GV_SESSDAY     "VahidBot_SessionDay"
#define GV_STOP        "VahidBot_EmergencyStop"
#define GV_BALDAY      "VahidBot_BalDay"
#define GV_BALVAL      "VahidBot_BalVal"
#define HIST_BARS      320
#define DIR_NAME       "VahidBot"

//+------------------------------------------------------------------+
//| متغیرهای عمومی                                                    |
//+------------------------------------------------------------------+
string  gSymbols[];
int     gSymbolCount = 0;
bool    gEmergencyStop = false;
int     gNyStartMin = 480;   // 08:00 نیویورک
int     gNyEndMin = 1020;    // 17:00 نیویورک
ENUM_ORDER_TYPE_FILLING gFilling = ORDER_FILLING_FOK;
uint    gLastRetcode = 0;
string  gLastRetdesc = "";
ulong   gLastOrderTicket = 0;
datetime gLastScanAt = 0;
int     gLastScanDay = 0;
int     gLastReportDay = 0;
int     gSessionRanDay = 0;
datetime gRetryAt = 0;
int     gRetryCount = 0;
string  gLastDecision = "";
string  gLastAction = "";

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
   string months[12] = {"فروردین","اردیبهشت","خرداد","تیر","مرداد","شهریور","مهر","آبان","آذر","دی","بهمن","اسفند"};
   return FaDigits(IntegerToString(jd)) + " " + months[jm - 1] + " " + FaDigits(IntegerToString(jy));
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
//| زمان و روز — بر پایهٔ وقت نیویورک (ساعت جهانی + تغییر ساعت تابستانی)   |
//+------------------------------------------------------------------+
int NthSunday(int year, int month, int n)
{
   MqlDateTime d;
   d.year = year;
   d.mon = month;
   d.day = 1;
   d.hour = 12;
   d.min = 0;
   d.sec = 0;
   datetime t1 = StructToTime(d);
   MqlDateTime e;
   TimeToStruct(t1, e);
   int dow = e.day_of_week;               // 0 = یکشنبه
   int firstSun = 1 + ((7 - dow) % 7);
   return firstSun + (n - 1) * 7;
}

bool IsUsDst(datetime gmt)
{
   MqlDateTime g;
   TimeToStruct(gmt, g);
   int y = g.year;
   int marSun = NthSunday(y, 3, 2);       // دومین یکشنبهٔ مارس
   int novSun = NthSunday(y, 11, 1);      // اولین یکشنبهٔ نوامبر
   MqlDateTime a;
   a.year = y; a.mon = 3; a.day = marSun; a.hour = 7; a.min = 0; a.sec = 0;
   MqlDateTime b;
   b.year = y; b.mon = 11; b.day = novSun; b.hour = 6; b.min = 0; b.sec = 0;
   return (gmt >= StructToTime(a) && gmt < StructToTime(b));
}

datetime NowNy()
{
   datetime gmt = TimeGMT();
   if(gmt < 1000000000) return TimeTradeServer(); // اگر ساعت جهانی در دسترس نبود
   int off = IsUsDst(gmt) ? (-4 * 3600) : (-5 * 3600);
   return gmt + off;
}

int NyOffsetSeconds()
{
   return (int)(TimeTradeServer() - NowNy());
}

int Ymd(int shiftDays)
{
   datetime t = NowNy() - (datetime)shiftDays * 86400;
   MqlDateTime dt;
   TimeToStruct(t, dt);
   return dt.year * 10000 + dt.mon * 100 + dt.day;
}

datetime NyDayStartServer(int dayKey)
{
   MqlDateTime d;
   d.year = dayKey / 10000;
   d.mon = (dayKey / 100) % 100;
   d.day = dayKey % 100;
   d.hour = 0;
   d.min = 0;
   d.sec = 0;
   return StructToTime(d) + NyOffsetSeconds();
}

string HhmmNy()
{
   MqlDateTime dt;
   TimeToStruct(NowNy(), dt);
   return StringFormat("%02d:%02d", dt.hour, dt.min);
}

string NormHhmm(string s)
{
   s = TrimStr(s);
   if(StringLen(s) == 4 && StringGetCharacter(s, 1) == ':') s = "0" + s;
   if(StringLen(s) != 5 || StringGetCharacter(s, 2) != ':') return "";
   return s;
}

int HhmmToMin(string s)
{
   s = NormHhmm(s);
   if(s == "") return -1;
   int h = (int)StringToInteger(StringSubstr(s, 0, 2));
   int m = (int)StringToInteger(StringSubstr(s, 3, 2));
   if(h < 0 || h > 23 || m < 0 || m > 59) return -1;
   return h * 60 + m;
}

string MinToHhmm(int mins)
{
   int m = ((mins % 1440) + 1440) % 1440;
   return StringFormat("%02d:%02d", m / 60, m % 60);
}

//+------------------------------------------------------------------+
//| فایل‌های گزارش: daily.csv و session_YYYYMMDD.txt                    |
//+------------------------------------------------------------------+
string DailyCsvName() { return DIR_NAME + "\\daily.csv"; }
string SessionLogName(int day) { return StringFormat("%s\\session_%d.txt", DIR_NAME, day); }

void EnsureFolder()
{
   if(InpSaveReportFile) FolderCreate(DIR_NAME);
}

// append یک خط به لاگ سشن
void LogSession(int day, string text)
{
   if(!InpSaveReportFile) return;
   string name = SessionLogName(day);
   int h = FileOpen(name, FILE_READ|FILE_WRITE|FILE_TXT|FILE_UNICODE);
   if(h == INVALID_HANDLE) h = FileOpen(name, FILE_WRITE|FILE_TXT|FILE_UNICODE);
   if(h == INVALID_HANDLE) return;
   FileSeek(h, 0, SEEK_END);
   FileWriteString(h, FaClock(TimeTradeServer()) + " " + text + "\r\n");
   FileClose(h);
}

double AvgDailyProfit(int days, int excludeDay)
{
   int h = FileOpen(DailyCsvName(), FILE_READ|FILE_TXT|FILE_UNICODE);
   if(h == INVALID_HANDLE) return 0.0;
   string rows[];
   ArrayResize(rows, 0);
   while(!FileIsEnding(h))
   {
      string s = TrimStr(FileReadString(h));
      if(s == "") continue;
      string parts[];
      int cnt = StringSplit(s, ',', parts);
      if(cnt < 2) continue;
      int day = (int)StringToInteger(parts[0]);
      if(day <= 0 || day == excludeDay) continue;
      AddLine(rows, s);
   }
   FileClose(h);
   int n = ArraySize(rows);
   if(n == 0) return 0.0;
   int from = (n > days) ? (n - days) : 0;
   double sum = 0.0;
   int cnt = 0;
   for(int i = from; i < n; i++)
   {
      string parts[];
      if(StringSplit(rows[i], ',', parts) < 2) continue;
      double v = StringToDouble(parts[1]);
      if(!MathIsValidNumber(v)) continue;
      sum += v;
      cnt++;
   }
   return cnt > 0 ? sum / cnt : 0.0;
}

void AppendDaily(int day, double realized, double goal)
{
   if(!InpSaveReportFile) return;
   string keep[];
   ArrayResize(keep, 0);
   string key = IntegerToString(day) + ",";
   int h = FileOpen(DailyCsvName(), FILE_READ|FILE_TXT|FILE_UNICODE);
   if(h != INVALID_HANDLE)
   {
      while(!FileIsEnding(h))
      {
         string s = TrimStr(FileReadString(h));
         if(s == "") continue;
         if(StringFind(s, key, 0) == 0) continue; // خط قبلی همین روز
         AddLine(keep, s);
      }
      FileClose(h);
   }
   AddLine(keep, IntegerToString(day) + "," + DoubleToString(realized, 2) + "," + DoubleToString(goal, 2));
   int w = FileOpen(DailyCsvName(), FILE_WRITE|FILE_TXT|FILE_UNICODE);
   if(w == INVALID_HANDLE) return;
   for(int i = 0; i < ArraySize(keep); i++) FileWriteString(w, keep[i] + "\r\n");
   FileClose(w);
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
//| ATR روی تایم‌فریم ورود (کندل‌های بسته‌شده) — برای حد ضرر کوچک        |
//+------------------------------------------------------------------+
double AtrOnTimeframe(string sym, ENUM_TIMEFRAMES tf, int period)
{
   MqlRates r[];
   ArraySetAsSeries(r, false);
   int got = CopyRates(sym, tf, 1, period + 10, r);
   if(got < period + 1) return 0.0;
   return CalcAtrLast(r, period);
}

//+------------------------------------------------------------------+
//| تأیید روند تایم‌فریم ورود (EMA20/EMA50 + RSI) هم‌جهت با سیگنال        |
//+------------------------------------------------------------------+
bool EntryConfirmed(string sym, int side)
{
   if(!InpRequireEntryConfirm) return true;
   MqlRates r[];
   ArraySetAsSeries(r, false);
   int got = CopyRates(sym, InpEntryTf, 1, 120, r);
   if(got < 60) return true; // دادهٔ کافی نیست → مانع ورود نشو
   double closes[];
   ArrayResize(closes, got);
   for(int i = 0; i < got; i++) closes[i] = r[i].close;
   double ema20[], ema50[], rsi[];
   CalcEma(closes, 20, ema20);
   CalcEma(closes, 50, ema50);
   CalcRsi(closes, 14, rsi);
   int last = got - 1;
   double c = closes[last];
   if(side == 1)
   {
      if(!(c > ema20[last] && ema20[last] > ema50[last])) return false;
      if(rsi[last] > 75.0) return false;
      return true;
   }
   if(side == -1)
   {
      if(!(c < ema20[last] && ema20[last] < ema50[last])) return false;
      if(rsi[last] < 25.0) return false;
      return true;
   }
   return false;
}

//+------------------------------------------------------------------+
//| اسمارت مانی: ساختار (BOS/CHoCH)، اوردربلاک، FVG، سوییپ لیکوییدیتی     |
//+------------------------------------------------------------------+
struct SmcResult
{
   int    bias;       // 1 صعودی، -1 نزولی، 0 خنثی
   bool   choch;      // آخرین شکست تغییر روند بود
   bool   inOb;       // قیمت داخل/نزدیک اوردربلاک هم‌جهت
   bool   inFvg;      // قیمت داخل FVG هم‌جهت
   bool   sweep;      // سوییپ لیکوییدیتی هم‌جهت
   bool   discount;   // قیمت در ناحیهٔ ارزان (خرید) / گران (فروش)
   int    bonus;      // اثر روی درصد اطمینان
   string reasons;
};

bool SmcOnSeries(const MqlRates &r[], int side, SmcResult &res)
{
   res.bias = 0;
   res.choch = false;
   res.inOb = false;
   res.inFvg = false;
   res.sweep = false;
   res.discount = false;
   res.bonus = 0;
   res.reasons = "";

   int n = ArraySize(r);
   if(n < 60)
   {
      res.reasons = "کندل کافی برای تحلیل اسمارت مانی نیست";
      return false;
   }

   int piv = 3;
   double refHigh = 0.0, refLow = 0.0;
   int refHighIdx = -1, refLowIdx = -1;
   int trend = 0;
   int lastBreakIdx = -1;
   bool lastChoch = false;

   //--- ساختار بازار: پیوت‌های تأییدشده و شکست آن‌ها (BOS/CHoCH)
   for(int i = 0; i < n; i++)
   {
      int p = i - piv;
      if(p >= piv)
      {
         bool isH = true, isL = true;
         for(int k = 1; k <= piv; k++)
         {
            if(r[p].high <= r[p - k].high || r[p].high <= r[p + k].high) isH = false;
            if(r[p].low >= r[p - k].low || r[p].low >= r[p + k].low) isL = false;
         }
         if(isH) { refHigh = r[p].high; refHighIdx = p; }
         if(isL) { refLow = r[p].low; refLowIdx = p; }
      }
      if(refHighIdx >= 0 && i > refHighIdx && r[i].close > refHigh)
      {
         lastChoch = (trend == -1);
         trend = 1;
         lastBreakIdx = i;
         refHighIdx = -1;
      }
      else if(refLowIdx >= 0 && i > refLowIdx && r[i].close < refLow)
      {
         lastChoch = (trend == 1);
         trend = -1;
         lastBreakIdx = i;
         refLowIdx = -1;
      }
   }

   int bias = trend;
   if(lastBreakIdx < 0 || (n - 1 - lastBreakIdx) > 60) bias = 0; // شکست قدیمی ارزشی ندارد
   res.bias = bias;
   res.choch = lastChoch;

   double atr = CalcAtrLast(r, 14);
   if(!(atr > 0.0)) atr = r[n - 1].high - r[n - 1].low;
   double tol = atr * 0.5;
   double price = r[n - 1].close;

   string why = "";

   //--- اوردربلاک: آخرین کندل مخالف‌رنگ پیش از حرکت شکست‌ساز
   if(lastBreakIdx > 0 && bias != 0)
   {
      int j0 = MathMax(1, lastBreakIdx - 30);
      int best = -1;
      if(bias == 1)
      {
         for(int j = lastBreakIdx - 1; j >= j0; j--)
         {
            if(r[j].close < r[j].open) { best = j; break; }
         }
         if(best >= 0)
         {
            double zl = r[best].low, zh = r[best].high;
            if(price >= zl - tol && price <= zh + tol)
            {
               res.inOb = true;
               why += "قیمت داخل اوردربلاک صعودی؛ ";
            }
         }
      }
      else
      {
         for(int j = lastBreakIdx - 1; j >= j0; j--)
         {
            if(r[j].close > r[j].open) { best = j; break; }
         }
         if(best >= 0)
         {
            double zl = r[best].low, zh = r[best].high;
            if(price >= zl - tol && price <= zh + tol)
            {
               res.inOb = true;
               why += "قیمت داخل اوردربلاک نزولی؛ ";
            }
         }
      }
   }

   //--- FVG: شکاف سه‌کندلی (Imbalance) که هنوز پر نشده و قیمت داخل/نزدیک آن است
   {
      int from = MathMax(0, n - 60);
      int found = -1;
      double fLow = 0.0, fHigh = 0.0;
      for(int i = n - 3; i >= from; i--)
      {
         if(side == 1 && r[i + 2].low > r[i].high)
         {
            double gl = r[i].high, gh = r[i + 2].low;
            bool filled = false;
            for(int j = i + 3; j < n; j++)
            {
               if(r[j].low <= gl) { filled = true; break; }
            }
            if(!filled) { found = i; fLow = gl; fHigh = gh; break; }
         }
         else if(side == -1 && r[i + 2].high < r[i].low)
         {
            double gl = r[i + 2].high, gh = r[i].low;
            bool filled = false;
            for(int j = i + 3; j < n; j++)
            {
               if(r[j].high >= gh) { filled = true; break; }
            }
            if(!filled) { found = i; fLow = gl; fHigh = gh; break; }
         }
      }
      if(found >= 0)
      {
         if(price >= fLow - tol && price <= fHigh + tol)
         {
            res.inFvg = true;
            why += "قیمت داخل FVG (شکاف قیمتی) هم‌جهت؛ ";
         }
      }
   }

   //--- سوییپ لیکوییدیتی: سایه‌ای که کف/سقف قبلی را زد و برگشت
   {
      int back = 12;
      if(n > back + 10)
      {
         double priorLow = 1e100, priorHigh = -1e100;
         for(int j = n - back - 10; j < n - back; j++)
         {
            if(r[j].low < priorLow) priorLow = r[j].low;
            if(r[j].high > priorHigh) priorHigh = r[j].high;
         }
         for(int j = n - back; j < n; j++)
         {
            if(side == 1 && r[j].low < priorLow && r[j].close > priorLow)
            {
               res.sweep = true;
               why += "سوییپ لیکوییدیتی در کف و برگشت؛ ";
               break;
            }
            if(side == -1 && r[j].high > priorHigh && r[j].close < priorHigh)
            {
               res.sweep = true;
               why += "سوییپ لیکوییدیتی در سقف و برگشت؛ ";
               break;
            }
         }
      }
   }

   //--- ناحیهٔ ارزان/گران (Premium / Discount)
   {
      int lb = MathMin(n, 50);
      double hi = -1e100, lo = 1e100;
      for(int j = n - lb; j < n; j++)
      {
         if(r[j].high > hi) hi = r[j].high;
         if(r[j].low < lo) lo = r[j].low;
      }
      double mid = (hi + lo) / 2.0;
      if(hi > lo)
      {
         if(side == 1 && price < mid)
         {
            res.discount = true;
            why += "قیمت در ناحیهٔ ارزان (Discount)؛ ";
         }
         else if(side == -1 && price > mid)
         {
            res.discount = true;
            why += "قیمت در ناحیهٔ گران (Premium)؛ ";
         }
      }
   }

   //--- جمع امتیاز
   int bonus = 0;
   if(bias != 0)
   {
      if(bias == side)
      {
         bonus += 8;
         why = (res.choch ? "ساختار CHoCH (تغییر روند) هم‌جهت؛ " : "ساختار BOS (شکست روند) هم‌جهت؛ ") + why;
      }
      else
      {
         bonus -= 15;
         why = "ساختار اسمارت مانی خلاف جهت سیگنال؛ " + why;
      }
   }
   else
   {
      why = "ساختار بازار روشن نیست؛ " + why;
   }
   if(res.inOb) bonus += 5;
   if(res.inFvg) bonus += 4;
   if(res.sweep) bonus += 4;
   if(res.discount) bonus += 3;
   if(bonus > 20) bonus = 20;
   if(bonus < -20) bonus = -20;
   res.bonus = bonus;
   res.reasons = why;
   return true;
}

bool EvalSmc(string sym, int side, SmcResult &res)
{
   res.bias = 0;
   res.choch = false;
   res.inOb = false;
   res.inFvg = false;
   res.sweep = false;
   res.discount = false;
   res.bonus = 0;
   res.reasons = "";
   if(!InpUseSmc || side == 0) return false;

   MqlRates r[];
   ArraySetAsSeries(r, false);
   int got = CopyRates(sym, InpSmcTf, 1, 200, r);
   if(got < 60)
   {
      res.reasons = "کندل کافی برای تحلیل اسمارت مانی نیست";
      return false;
   }
   return SmcOnSeries(r, side, res);
}

//+------------------------------------------------------------------+
//| یادگیری از نتیجهٔ معاملات (Self-learning)                           |
//| هر معاملهٔ بسته‌شده با زمینه‌اش (نماد، جهت، دستهٔ اطمینان، امتیاز     |
//| اسمارت مانی، ساعت نیویورک) ثبت می‌شود و نرخ برد هر زمینه یاد گرفته  |
//| می‌شود؛ در تصمیم‌های بعدی اطمینان بر همین اساس کم/زیاد می‌شود.       |
//+------------------------------------------------------------------+
string gLearnKey[];
int    gLearnWin[];
int    gLearnLoss[];
datetime gLearnCheckAt = 0;

string LearnFileName()  { return DIR_NAME + "\\learn.csv"; }
string OrdersFileName() { return DIR_NAME + "\\orders.csv"; }

int LearnFind(string k)
{
   for(int i = 0; i < ArraySize(gLearnKey); i++)
      if(gLearnKey[i] == k) return i;
   return -1;
}

void LearnAdd(string k, int win, int loss)
{
   int i = LearnFind(k);
   if(i < 0)
   {
      i = ArraySize(gLearnKey);
      ArrayResize(gLearnKey, i + 1);
      ArrayResize(gLearnWin, i + 1);
      ArrayResize(gLearnLoss, i + 1);
      gLearnKey[i] = k;
      gLearnWin[i] = 0;
      gLearnLoss[i] = 0;
   }
   gLearnWin[i] += win;
   gLearnLoss[i] += loss;
}

void LearnReset(string k)
{
   int i = LearnFind(k);
   if(i < 0) return;
   int n = ArraySize(gLearnKey);
   for(int j = i; j < n - 1; j++)
   {
      gLearnKey[j] = gLearnKey[j + 1];
      gLearnWin[j] = gLearnWin[j + 1];
      gLearnLoss[j] = gLearnLoss[j + 1];
   }
   ArrayResize(gLearnKey, n - 1);
   ArrayResize(gLearnWin, n - 1);
   ArrayResize(gLearnLoss, n - 1);
}

void LearnLoad()
{
   ArrayResize(gLearnKey, 0);
   ArrayResize(gLearnWin, 0);
   ArrayResize(gLearnLoss, 0);
   int h = FileOpen(LearnFileName(), FILE_READ|FILE_TXT|FILE_UNICODE);
   if(h == INVALID_HANDLE) return;
   while(!FileIsEnding(h))
   {
      string s = TrimStr(FileReadString(h));
      if(s == "") continue;
      string p[];
      if(StringSplit(s, ',', p) < 3) continue;
      LearnAdd(p[0], (int)StringToInteger(p[1]), (int)StringToInteger(p[2]));
   }
   FileClose(h);
}

void LearnSave()
{
   FolderCreate(DIR_NAME);
   int h = FileOpen(LearnFileName(), FILE_WRITE|FILE_TXT|FILE_UNICODE);
   if(h == INVALID_HANDLE) return;
   for(int i = 0; i < ArraySize(gLearnKey); i++)
      FileWriteString(h, gLearnKey[i] + "," + IntegerToString(gLearnWin[i]) + "," + IntegerToString(gLearnLoss[i]) + "\r\n");
   FileClose(h);
}

double LearnKeyRate(string k, int &cnt)
{
   cnt = 0;
   int i = LearnFind(k);
   if(i < 0) return 0.5;
   cnt = gLearnWin[i] + gLearnLoss[i];
   return ((double)gLearnWin[i] + 1.0) / ((double)cnt + 2.0); // هموارشده (Bayes)
}

string HourBucket(int nyHour)
{
   if(nyHour < 10) return "H0";
   if(nyHour < 13) return "H1";
   if(nyHour < 16) return "H2";
   return "H3";
}

string BonusBucket(int bonus)
{
   if(bonus <= -10) return "B0";
   if(bonus < 0) return "B1";
   if(bonus < 8) return "B2";
   if(bonus < 15) return "B3";
   return "B4";
}

string ConfBucket(int conf)
{
   if(conf < 65) return "C0";
   if(conf < 75) return "C1";
   if(conf < 85) return "C2";
   return "C3";
}

int NyHourOf(datetime serverTime)
{
   MqlDateTime dt;
   TimeToStruct(serverTime - NyOffsetSeconds(), dt);
   return dt.hour;
}

// پیش‌بینی درصد اطمینان بر اساس دانش یادگرفته‌شده
int LearnAdjFor(string sym, int side, int bonus, int conf, string &bestWhy)
{
   bestWhy = "";
   if(!InpUseLearning || side == 0) return 0;

   string sideS = (side == 1) ? "buy" : "sell";
   int nyHour = NyHourOf(TimeTradeServer());

   string keys[5];
   keys[0] = "SYM:" + sym + ":" + sideS;
   keys[1] = "SIDE:" + sideS;
   keys[2] = "BONUS:" + BonusBucket(bonus) + ":" + sideS;
   keys[3] = "CONF:" + ConfBucket(conf);
   keys[4] = "HOUR:" + HourBucket(nyHour);

   double sum = 0.0;
   int used = 0;
   double bestDev = 0.0;
   string bestKey = "";

   for(int i = 0; i < 5; i++)
   {
      int cnt = 0;
      double r = LearnKeyRate(keys[i], cnt);
      if(cnt < InpLearnMinSamples) continue;
      double dev = (r - 0.5) * 2.0;
      sum += dev;
      used++;
      if(MathAbs(dev) > MathAbs(bestDev)) { bestDev = dev; bestKey = keys[i]; }
   }

   if(used == 0) return 0;
   double adj = sum / (double)used * InpLearnMaxAdj * InpLearnStrength;
   int a = (int)MathRound(adj);
   int lim = (int)MathMax(1.0, InpLearnMaxAdj);
   if(a > lim) a = lim;
   if(a < -lim) a = -lim;

   if(bestKey != "")
   {
      int cnt2 = 0;
      double r2 = LearnKeyRate(bestKey, cnt2);
      bestWhy = "تاریخچهٔ " + bestKey + ": برد " + Fa1(r2 * 100.0) + "٪ در " + IntegerToString(cnt2) + " نمونه";
   }
   return a;
}

// ثبت ویژگی‌های سفارش برای یادگیری بعد از بسته شدن
void JournalAdd(string sym, int side, int conf, int bonus)
{
   FolderCreate(DIR_NAME);
   int h = FileOpen(OrdersFileName(), FILE_READ|FILE_WRITE|FILE_TXT|FILE_UNICODE);
   if(h == INVALID_HANDLE) h = FileOpen(OrdersFileName(), FILE_WRITE|FILE_TXT|FILE_UNICODE);
   if(h == INVALID_HANDLE) return;
   FileSeek(h, 0, SEEK_END);
   string line = IntegerToString((long)gLastOrderTicket) + "," + sym + "," + IntegerToString(side) + "," +
                 IntegerToString(conf) + "," + IntegerToString(bonus) + "," +
                 IntegerToString((long)TimeTradeServer()) + ",0\r\n";
   FileWriteString(h, line);
   FileClose(h);
}

// بررسی معاملات بسته‌شده و به‌روزرسانی دانش
void UpdateLearning()
{
   if(!InpUseLearning) return;
   datetime now = TimeTradeServer();
   if(gLearnCheckAt > 0 && (now - gLearnCheckAt) < 45) return;
   gLearnCheckAt = now;

   string rows[];
   ArrayResize(rows, 0);
   int h = FileOpen(OrdersFileName(), FILE_READ|FILE_TXT|FILE_UNICODE);
   if(h == INVALID_HANDLE) return;
   while(!FileIsEnding(h))
   {
      string s = TrimStr(FileReadString(h));
      if(s != "") AddLine(rows, s);
   }
   FileClose(h);
   int total = ArraySize(rows);
   if(total == 0) return;

   if(!HistorySelect(now - 14 * 86400, now + 60)) return;
   int dtot = HistoryDealsTotal();
   bool changed = false;

   for(int i = 0; i < dtot; i++)
   {
      ulong tk = HistoryDealGetTicket(i);
      if(tk == 0) continue;
      if(HistoryDealGetInteger(tk, DEAL_MAGIC) != InpMagic) continue;
      ENUM_DEAL_ENTRY en = (ENUM_DEAL_ENTRY)HistoryDealGetInteger(tk, DEAL_ENTRY);
      if(en != DEAL_ENTRY_OUT && en != DEAL_ENTRY_OUT_BY) continue;

      long posId = (long)HistoryDealGetInteger(tk, DEAL_POSITION_ID);
      datetime dtime = (datetime)HistoryDealGetInteger(tk, DEAL_TIME);
      string dsym = HistoryDealGetString(tk, DEAL_SYMBOL);
      double profit = HistoryDealGetDouble(tk, DEAL_PROFIT) + HistoryDealGetDouble(tk, DEAL_COMMISSION) +
                      HistoryDealGetDouble(tk, DEAL_SWAP);

      int match = -1;
      for(int r = 0; r < total && match < 0; r++)
      {
         string p[];
         if(StringSplit(rows[r], ',', p) < 7) continue;
         if(p[6] != "0") continue;
         if((long)StringToInteger(p[0]) == posId) match = r;
      }
      if(match < 0)
      {
         for(int r = 0; r < total; r++)
         {
            string p[];
            if(StringSplit(rows[r], ',', p) < 7) continue;
            if(p[6] != "0") continue;
            if(p[1] != dsym) continue;
            if((long)StringToInteger(p[5]) > (long)dtime) continue;
            match = r;
         }
      }
      if(match < 0) continue;

      string p[];
      if(StringSplit(rows[match], ',', p) < 7) continue;
      int side = (int)StringToInteger(p[2]);
      int conf = (int)StringToInteger(p[3]);
      int bonus = (int)StringToInteger(p[4]);
      datetime otime = (datetime)StringToInteger(p[5]);

      if(profit != 0.0)
      {
         int win = (profit > 0.0) ? 1 : 0;
         string sideS = (side == 1) ? "buy" : "sell";
         int nyH = NyHourOf(otime);
         LearnAdd("SYM:" + p[1] + ":" + sideS, win, 1 - win);
         LearnAdd("SIDE:" + sideS, win, 1 - win);
         LearnAdd("BONUS:" + BonusBucket(bonus) + ":" + sideS, win, 1 - win);
         LearnAdd("CONF:" + ConfBucket(conf), win, 1 - win);
         LearnAdd("HOUR:" + HourBucket(nyH), win, 1 - win);
         string line = "یادگیری از معاملهٔ " + p[1] + " (" + (side == 1 ? "خرید" : "فروش") + "، اطمینان " +
                       IntegerToString(conf) + "٪، اسمارت مانی " + IntegerToString(bonus) + "): " +
                       (win == 1 ? "برد" : "باخت") + " " + FaMoney(profit) + " → دانش به‌روز شد";
         Print(line);
         LogSession(Ymd(0), line);
      }

      p[6] = "1";
      string merged = "";
      for(int q = 0; q < ArraySize(p); q++) merged += ((q > 0) ? "," : "") + p[q];
      rows[match] = merged;
      changed = true;
   }

   if(changed)
   {
      int w = FileOpen(OrdersFileName(), FILE_WRITE|FILE_TXT|FILE_UNICODE);
      if(w != INVALID_HANDLE)
      {
         for(int r = 0; r < total; r++) FileWriteString(w, rows[r] + "\r\n");
         FileClose(w);
      }
      LearnSave();
   }
}

string LearnSummary()
{
   int keys = ArraySize(gLearnKey);
   int w = 0, l = 0;
   for(int i = 0; i < keys; i++) { w += gLearnWin[i]; l += gLearnLoss[i]; }
   if(w + l == 0) return "هنوز تجربه‌ای ثبت نشده";
   return IntegerToString(keys) + " زمینه · " + IntegerToString(w + l) + " نتیجه (" +
          IntegerToString(w) + " برد / " + IntegerToString(l) + " باخت · برد " +
          Fa1((double)w / (double)(w + l) * 100.0) + "٪)";
}

//+------------------------------------------------------------------+
//| تحلیل لحظه‌ای از اینترنت: تقویم اقتصادی متاتریدر + ترس و طمع        |
//+------------------------------------------------------------------+
string gCalCur[8];
bool   gCalBlocked[8];
string gCalName[8];
datetime gCalAt[8];
int    gCalCount = 0;

bool CalendarCurrencyBlocked(string cur, string &evName)
{
   evName = "";
   for(int i = 0; i < gCalCount; i++)
   {
      if(gCalCur[i] == cur)
      {
         if(TimeTradeServer() - gCalAt[i] < 300)
         {
            evName = gCalName[i];
            return gCalBlocked[i];
         }
         gCalAt[i] = 0; // منقضی شد → دوباره بگیر
      }
   }

   datetime now = TimeTradeServer();
   datetime from = now - InpNewsAvoidMin * 60;
   datetime to = now + InpNewsAvoidMin * 60;
   bool blocked = false;
   string name = "";
   MqlCalendarValue vals[];
   ResetLastError();
   if(CalendarValueHistory(vals, from, to, NULL, cur))
   {
      int n = ArraySize(vals);
      for(int i = 0; i < n; i++)
      {
         MqlCalendarEvent evc;
         if(!CalendarEventById(vals[i].event_id, evc)) continue;
         if(evc.importance != CALENDAR_IMPORTANCE_HIGH) continue;
         blocked = true;
         name = evc.name;
         break;
      }
   }

   int idx = -1;
   for(int i = 0; i < gCalCount; i++)
      if(gCalCur[i] == cur) { idx = i; break; }
   if(idx < 0 && gCalCount < 8)
   {
      idx = gCalCount;
      gCalCur[idx] = cur;
      gCalCount++;
   }
   if(idx >= 0)
   {
      gCalBlocked[idx] = blocked;
      gCalName[idx] = name;
      gCalAt[idx] = now;
   }
   evName = name;
   return blocked;
}

bool NewsBlocked(string sym, string &why)
{
   why = "";
   if(!InpUseCalendar || InpNewsAvoidMin <= 0) return false;
   string c1 = SymbolInfoString(sym, SYMBOL_CURRENCY_BASE);
   string c2 = SymbolInfoString(sym, SYMBOL_CURRENCY_PROFIT);
   if(c1 == "" && c2 == "") return false;
   string curs[2];
   int cc = 0;
   if(c1 != "") { curs[cc] = c1; cc++; }
   if(c2 != "" && c2 != c1) { curs[cc] = c2; cc++; }
   for(int i = 0; i < cc; i++)
   {
      string evName = "";
      if(CalendarCurrencyBlocked(curs[i], evName))
      {
         why = "خبر مهم تقویم اقتصادی (" + curs[i] + (evName != "" ? " — " + evName : "") + ") در ±" +
               IntegerToString(InpNewsAvoidMin) + " دقیقه";
         return true;
      }
   }
   return false;
}

double gFngVal = -1.0;
datetime gFngAt = 0;

bool IsCryptoSymbol(string sym)
{
   string ups = sym;
   StringToUpper(ups);
   string coins[] = {"BTC", "ETH", "XRP", "SOL", "DOGE", "ADA", "LTC", "BNB", "DOT", "AVAX", "LINK", "MATIC",
                     "SHIB", "TRX", "BCH", "ATOM", "XMR", "ETC", "XLM", "FIL", "NEAR", "APT", "ARB", "OP",
                     "SUI", "TON", "PEPE", "UNI", "AAVE"};
   for(int i = 0; i < ArraySize(coins); i++)
      if(StringFind(ups, coins[i], 0) >= 0) return true;
   return false;
}

// شاخص ترس و طمع (crypto) از alternative.me — نیاز به اجازهٔ WebRequest دارد
double GetFearGreed()
{
   if(!InpUseWebSentiment) return -1.0;
   datetime now = TimeTradeServer();
   if(gFngVal >= 0.0 && (now - gFngAt) < 1800) return gFngVal;

   char data[], result[];
   string resHeaders = "";
   ResetLastError();
   int code = WebRequest("GET", InpFngUrl, "", 5000, data, result, resHeaders);
   if(code != 200)
   {
      if(gFngVal >= 0.0) return gFngVal;
      return -1.0;
   }
   string body = CharArrayToString(result);
   int pos = StringFind(body, "\"value\"", 0);
   if(pos < 0) return -1.0;
   pos = StringFind(body, ":", pos);
   if(pos < 0) return -1.0;
   string nums = "";
   int n = StringLen(body);
   for(int i = pos + 1; i < n; i++)
   {
      ushort ch = StringGetCharacter(body, i);
      if(ch >= '0' && ch <= '9') nums += ShortToString(ch);
      else if(nums != "") break;
   }
   if(nums == "") return -1.0;
   double v = (double)StringToInteger(nums);
   gFngVal = v;
   gFngAt = now;
   return v;
}

//+------------------------------------------------------------------+
//| ارزیابی سری‌ها → سیگنال + درصد اطمینان + ATR                        |
//+------------------------------------------------------------------+
bool EvalSeries(const MqlRates &r[], const MqlRates &h4[], SigResult &res)
{
   res.side = 0;
   res.confidence = 0;
   res.atr = 0.0;
   res.close = 0.0;
   res.reasons = "";

   int n = ArraySize(r);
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
   int hn = ArraySize(h4);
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
   double confD = ((double)strength - (double)other * 0.4) / 50.0 * 100.0;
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

bool EvalSymbol(string sym, SigResult &res)
{
   res.side = 0;
   res.confidence = 0;
   res.atr = 0.0;
   res.close = 0.0;
   res.reasons = "";

   if(!SymbolSelect(sym, true))
   {
      res.reasons = "نماد در Market Watch پیدا نشد";
      return false;
   }

   MqlRates r[], h4[];
   ArraySetAsSeries(r, false);
   ArraySetAsSeries(h4, false);
   int n = CopyRates(sym, PERIOD_D1, 1, HIST_BARS, r);  // از کندل بسته‌شده به قبل
   if(n < 60)
   {
      res.reasons = "کندل روزانهٔ کافی موجود نیست";
      return false;
   }
   int hn = CopyRates(sym, PERIOD_H4, 1, 160, h4);
   if(hn < 0) hn = 0;
   return EvalSeries(r, h4, res);
}

//+------------------------------------------------------------------+
//| سفارش، حذف سفارش، روش اجرا                                        |
//+------------------------------------------------------------------+
void SetFillingFor(string sym)
{
   long fm = SymbolInfoInteger(sym, SYMBOL_FILLING_MODE);
   if((fm & SYMBOL_FILLING_FOK) != 0) gFilling = ORDER_FILLING_FOK;
   else if((fm & SYMBOL_FILLING_IOC) != 0) gFilling = ORDER_FILLING_IOC;
   else gFilling = ORDER_FILLING_RETURN;
}

bool PlaceLimitTicket(string sym, int side, double vol, double price, double sl, double tp, string cmt)
{
   // اگر روش اجرای پیش‌فرض را بروکر نپذیرفت، بقیهٔ حالت‌ها هم امتحان می‌شود
   ENUM_ORDER_TYPE_FILLING fills[4];
   int nf = 0;
   fills[nf++] = gFilling;
   if(gFilling != ORDER_FILLING_RETURN) fills[nf++] = ORDER_FILLING_RETURN;
   if(gFilling != ORDER_FILLING_FOK) fills[nf++] = ORDER_FILLING_FOK;
   if(gFilling != ORDER_FILLING_IOC) fills[nf++] = ORDER_FILLING_IOC;

   for(int f = 0; f < nf; f++)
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
      req.type_filling = fills[f];
      req.type_time    = ORDER_TIME_GTC;
      req.comment      = cmt;
      bool ok = OrderSend(req, res);
      gLastRetcode = res.retcode;
      gLastRetdesc = res.comment;
      gLastOrderTicket = res.order;
      bool done = ok && (res.retcode == TRADE_RETCODE_DONE || res.retcode == TRADE_RETCODE_PLACED || res.retcode == TRADE_RETCODE_DONE_PARTIAL);
      if(done) return true;
      // فقط اگر مشکل روش اجرا بود حالت بعدی را امتحان کن
      if(res.retcode != TRADE_RETCODE_INVALID_FILL) return false;
   }
   return false;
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

void ExpireOldOrders()
{
   if(InpOrderExpireMin <= 0) return;
   datetime now = TimeTradeServer();
   for(int i = OrdersTotal() - 1; i >= 0; i--)
   {
      ulong tk = OrderGetTicket(i);
      if(tk == 0) continue;
      if(OrderGetInteger(ORDER_MAGIC) != InpMagic) continue;
      ENUM_ORDER_TYPE ot = (ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE);
      if(ot != ORDER_TYPE_BUY_LIMIT && ot != ORDER_TYPE_SELL_LIMIT) continue;
      datetime setup = (datetime)OrderGetInteger(ORDER_TIME_SETUP);
      if(now - setup >= (datetime)(InpOrderExpireMin * 60))
      {
         string sym = OrderGetString(ORDER_SYMBOL);
         if(DeleteTicket(tk))
         {
            string line = "سفارش limit پرنشدهٔ " + sym + " پس از " + IntegerToString(InpOrderExpireMin) + " دقیقه لغو شد";
            Print(line);
            LogSession(Ymd(0), line);
         }
      }
   }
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
      double pt = SymbolInfoDouble(sym, SYMBOL_POINT);
      if(sp >= 0 && pt > 0.0)
      {
         bid = fallbackClose;
         ask = fallbackClose + (double)sp * pt;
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
//| شمارش‌ها و سود و زیان                                              |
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

double FloatingPnl()
{
   double sum = 0.0;
   int total = PositionsTotal();
   for(int i = 0; i < total; i++)
   {
      if(PositionGetTicket(i) == 0) continue;
      if(PositionGetInteger(POSITION_MAGIC) != InpMagic) continue;
      sum += PositionGetDouble(POSITION_PROFIT) + PositionGetDouble(POSITION_SWAP);
   }
   return sum;
}

double RealizedOnDay(int dayKey)
{
   datetime from = NyDayStartServer(dayKey);
   datetime to = from + 86400;
   if(from > TimeTradeServer() + 60) return 0.0; // روز آینده
   if(!HistorySelect(from - 60, to + 60)) return 0.0;
   int total = HistoryDealsTotal();
   double sum = 0.0;
   for(int i = 0; i < total; i++)
   {
      ulong tk = HistoryDealGetTicket(i);
      if(tk == 0) continue;
      if(HistoryDealGetInteger(tk, DEAL_MAGIC) != InpMagic) continue;
      datetime t = (datetime)HistoryDealGetInteger(tk, DEAL_TIME);
      if(t < from || t >= to) continue;
      sum += HistoryDealGetDouble(tk, DEAL_PROFIT) + HistoryDealGetDouble(tk, DEAL_COMMISSION) + HistoryDealGetDouble(tk, DEAL_SWAP);
   }
   return sum;
}

double RealizedToday()
{
   return RealizedOnDay(Ymd(0));
}

int TradesTodayCount()
{
   int dayKey = Ymd(0);
   datetime from = NyDayStartServer(dayKey);
   datetime to = from + 86400;
   if(!HistorySelect(from - 60, to + 60)) return 0;
   int total = HistoryDealsTotal();
   int cnt = 0;
   for(int i = 0; i < total; i++)
   {
      ulong tk = HistoryDealGetTicket(i);
      if(tk == 0) continue;
      if(HistoryDealGetInteger(tk, DEAL_MAGIC) != InpMagic) continue;
      datetime t = (datetime)HistoryDealGetInteger(tk, DEAL_TIME);
      if(t < from || t >= to) continue;
      if((ENUM_DEAL_ENTRY)HistoryDealGetInteger(tk, DEAL_ENTRY) == DEAL_ENTRY_IN) cnt++;
   }
   return cnt;
}

//+------------------------------------------------------------------+
//| آمار معاملات بسته‌شدهٔ امروز (برد/باخت) برای نرخ برد                  |
//+------------------------------------------------------------------+
void TodayTradeStats(int &wins, int &losses)
{
   wins = 0;
   losses = 0;
   int dayKey = Ymd(0);
   datetime from = NyDayStartServer(dayKey);
   datetime to = from + 86400;
   if(!HistorySelect(from - 60, to + 60)) return;
   int total = HistoryDealsTotal();
   for(int i = 0; i < total; i++)
   {
      ulong tk = HistoryDealGetTicket(i);
      if(tk == 0) continue;
      if(HistoryDealGetInteger(tk, DEAL_MAGIC) != InpMagic) continue;
      datetime t = (datetime)HistoryDealGetInteger(tk, DEAL_TIME);
      if(t < from || t >= to) continue;
      ENUM_DEAL_ENTRY en = (ENUM_DEAL_ENTRY)HistoryDealGetInteger(tk, DEAL_ENTRY);
      if(en != DEAL_ENTRY_OUT && en != DEAL_ENTRY_OUT_BY) continue;
      double p = HistoryDealGetDouble(tk, DEAL_PROFIT) + HistoryDealGetDouble(tk, DEAL_COMMISSION) + HistoryDealGetDouble(tk, DEAL_SWAP);
      if(p > 0.0) wins++;
      else if(p < 0.0) losses++;
   }
}

double WinRateToday()
{
   int w = 0, l = 0;
   TodayTradeStats(w, l);
   if(w + l <= 0) return 0.0;
   return (double)w / (double)(w + l) * 100.0;
}

string TfName(ENUM_TIMEFRAMES tf)
{
   string s = EnumToString(tf);
   if(StringFind(s, "PERIOD_", 0) == 0) s = StringSubstr(s, 7);
   return s;
}

//+------------------------------------------------------------------+
//| هدف سود روزانه + جبران ضرر                                          |
//+------------------------------------------------------------------+
double DayStartBalance(int today, double balance)
{
   if(GlobalVariableCheck(GV_BALDAY) && (int)GlobalVariableGet(GV_BALDAY) == today)
      return GlobalVariableGet(GV_BALVAL);
   GlobalVariableSet(GV_BALDAY, (double)today);
   GlobalVariableSet(GV_BALVAL, balance);
   return balance;
}

double DailyGoal(int today, double balStart)
{
   double base = balStart * InpDailyTargetPct / 100.0;
   double avg = AvgDailyProfit(7, today);
   double boosted = avg * (1.0 + InpAvgBoostPct / 100.0);
   double goal = MathMax(base, boosted);
   if(goal <= 0.0) goal = base;
   return goal;
}

double RiskAmountToday(double balance, double goal, double realized)
{
   if(realized >= goal) return 0.0; // هدف سود روزانه رسید
   double normal = balance * InpRiskPct / 100.0;
   double need = (goal - realized) / MathMax(0.1, InpTpRR); // هر برد = TP×ریسک
   double risk = MathMax(normal, need);
   double cap = normal * InpRecoveryMaxMult;
   if(risk > cap) risk = cap;
   if(risk > balance * 0.02) risk = balance * 0.02;
   return risk;
}

bool DailyLossHit(double balStart, double realized)
{
   if(!(balStart > 0.0)) return false;
   return (-realized) / balStart * 100.0 >= InpMaxDailyLossPct;
}

//+------------------------------------------------------------------+
//| حجم بر اساس ریسک + بررسی حاشیه (بدون اهرم اضافه)                     |
//+------------------------------------------------------------------+
double CalcVolume(string sym, int side, double entry, double slDist, double riskAmount, double freeMargin)
{
   if(entry <= 0.0 || slDist <= 0.0 || riskAmount <= 0.0) return 0.0;
   double tickVal = SymbolInfoDouble(sym, SYMBOL_TRADE_TICK_VALUE);
   double tickSize = SymbolInfoDouble(sym, SYMBOL_TRADE_TICK_SIZE);
   if(tickVal <= 0.0 || tickSize <= 0.0) return 0.0;
   double lossPerLot = (slDist / tickSize) * tickVal;
   if(lossPerLot <= 0.0) return 0.0;
   double vol = riskAmount / lossPerLot;
   double step = SymbolInfoDouble(sym, SYMBOL_VOLUME_STEP);
   double vmin = SymbolInfoDouble(sym, SYMBOL_VOLUME_MIN);
   double vmax = SymbolInfoDouble(sym, SYMBOL_VOLUME_MAX);
   if(step <= 0.0) step = 0.01;
   vol = MathFloor(vol / step + 1e-9) * step;
   if(vmax > 0.0 && vol > vmax) vol = MathFloor(vmax / step + 1e-9) * step;
   if(vol <= 0.0) return 0.0;

   double margin = 0.0;
   ENUM_ORDER_TYPE ot = (side == 1) ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
   if(OrderCalcMargin(ot, sym, vol, entry, margin) && margin > 0.0 && freeMargin > 0.0)
   {
      double cap = freeMargin * 0.98;
      if(margin > cap) vol = MathFloor(vol * (cap / margin) / step + 1e-9) * step;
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
//| یک بررسی کامل (در شروع سشن و هر چند دقیقه در سشن)                     |
//+------------------------------------------------------------------+
void RunScan(bool kickoff)
{
   gLastScanAt = TimeTradeServer();
   int today = Ymd(0);
   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   double freeMargin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
   string ccy = AccountInfoString(ACCOUNT_CURRENCY);
   double balStart = DayStartBalance(today, balance);
   double realized = RealizedToday();
   double goal = DailyGoal(today, balStart);
   bool canTrade = (TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) != 0) &&
                   (AccountInfoInteger(ACCOUNT_TRADE_ALLOWED) != 0) &&
                   (MQLInfoInteger(MQL_TRADE_ALLOWED) != 0);

   // نرخ برد هدف: اگر امروز نرخ برد از هدف کمتر شد، فقط سیگنال‌های قوی‌تر پذیرفته می‌شوند
   int winsToday = 0, lossesToday = 0;
   TodayTradeStats(winsToday, lossesToday);
   int closedToday = winsToday + lossesToday;
   double winRate = (closedToday > 0) ? (double)winsToday / (double)closedToday * 100.0 : 0.0;

   string lines[];
   ArrayResize(lines, 0);
   if(kickoff)
   {
      AddLine(lines, "بررسی روزانه — " + FaDate(TimeTradeServer()) + " · نیویورک " + HhmmNy() + " · سرور " + FaClock(TimeTradeServer()));
      AddLine(lines, "بروکر: " + AccountInfoString(ACCOUNT_COMPANY) + " · حساب: " + IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN)) +
                    " · موجودی: " + FaMoney(balance) + " " + ccy);
      AddLine(lines, "هدف سود روزانه: " + FaMoney(goal) + " " + ccy +
                    " · سود/زیان امروز: " + FaMoney(realized) + " " + ccy +
                    " · میانگین ۷ روز: " + FaMoney(AvgDailyProfit(7, today)) + " " + ccy);
      AddLine(lines, "حالت: " + (InpDryRun ? "آزمون خشک" : "واقعی") +
                    (canTrade ? "" : " · اجازهٔ معامله در متاتریدر روشن نیست (Algo Trading)") +
                    " · نمادها: " + IntegerToString(gSymbolCount));
      AddLine(lines, "تایم‌فریم ورود: " + TfName(InpEntryTf) + " · اسمارت مانی: " +
                    (InpUseSmc ? "روشن (" + TfName(InpSmcTf) + " — ساختار/OB/FVG)" : "خاموش") +
                    " · نرخ برد امروز: " +
                    (winsToday + lossesToday > 0 ? Fa1(winRate) + "٪ (" + IntegerToString(winsToday) + " برد / " + IntegerToString(lossesToday) + " باخت)" : "هنوز معاملهٔ بسته‌شده‌ای نیست") +
                    " · نرخ برد هدف: " + Fa1(InpTargetWinRatePct) + "٪");
      AddLine(lines, "یادگیری: " + (InpUseLearning ? "روشن — " + LearnSummary() : "خاموش") +
                    " · اخبار تقویم اقتصادی: " + (InpUseCalendar ? "فیلتر ±" + IntegerToString(InpNewsAvoidMin) + " دقیقه" : "خاموش") +
                    " · ترس و طمع: " + (InpUseWebSentiment ? "روشن" : "خاموش"));
      string full = JoinLines(lines, "\r\n");
      Print(full);
      LogSession(today, full);
   }

   if(gSymbolCount == 0)
   {
      Print("هیچ نمادی برای بررسی نیست — نمادهای Market Watch را باز کنید یا حالت فهرست دستی را با نام دقیق بروکر پر کنید");
      return;
   }

   int placed = 0, skipped = 0;
   int tradesToday = TradesTodayCount();
   int nNoData = 0, nWait = 0, nLowConf = 0, nSpread = 0, nBlocked = 0, nFailed = 0;

   int minConf = InpMinConfidence;
   if(InpWinRateBoostPct > 0 && closedToday >= InpWinRateMinTrades && winRate < InpTargetWinRatePct)
   {
      minConf = MathMin(100, InpMinConfidence + InpWinRateBoostPct);
      string wmsg = "نرخ برد امروز " + Fa1(winRate) + "٪ (کمتر از هدف " + Fa1(InpTargetWinRatePct) +
                    "٪) — حداقل اطمینان به " + IntegerToString(minConf) + "٪ بالا رفت";
      Print(wmsg);
      LogSession(today, wmsg);
   }

   for(int si = 0; si < gSymbolCount; si++)
   {
      string sym = gSymbols[si];
      string skipReason = "";
      SigResult ev;

      if(!EvalSymbol(sym, ev))
      {
         string line = "- " + sym + ": صبر | " + (ev.reasons == "" ? "بررسی نشد" : ev.reasons);
         Print(line);
         LogSession(today, line);
         skipped++;
         nNoData++;
         continue;
      }

      string sigName = (ev.side == 1) ? "خرید" : ((ev.side == -1) ? "فروش" : "صبر");

      //--- اسمارت مانی: ساختار بازار (BOS/CHoCH)، اوردربلاک، FVG، سوییپ لیکوییدیتی
      SmcResult smc;
      smc.bias = 0;
      smc.choch = false;
      smc.inOb = false;
      smc.inFvg = false;
      smc.sweep = false;
      smc.discount = false;
      smc.bonus = 0;
      smc.reasons = "";
      int adjConf = ev.confidence;
      if(InpUseSmc && ev.side != 0)
      {
         if(EvalSmc(sym, ev.side, smc))
            adjConf = (int)MathMax(0, MathMin(100, ev.confidence + smc.bonus));
      }

      //--- یادگیری از معاملات گذشته: اطمینان بر اساس نرخ برد یادگرفته‌شده تنظیم می‌شود
      string aiWhy = "";
      if(InpUseSmc && smc.reasons != "") aiWhy += smc.reasons;
      if(ev.side != 0)
      {
         if(InpUseLearning)
         {
            string lwhy = "";
            int ladj = LearnAdjFor(sym, ev.side, smc.bonus, adjConf, lwhy);
            if(ladj != 0)
            {
               adjConf = (int)MathMax(0.0, MathMin(100.0, (double)adjConf + (double)ladj));
               aiWhy += "یادگیری " + (ladj > 0 ? "+" : "") + IntegerToString(ladj) + "٪" +
                        (lwhy != "" ? " (" + lwhy + ")" : "") + "؛ ";
            }
         }
         //--- شاخص ترس و طمع برای نمادهای کریپتو (نگاه خلاف‌جهت به احساسات افراطی)
         if(InpUseWebSentiment && IsCryptoSymbol(sym))
         {
            double fng = GetFearGreed();
            if(fng >= 0.0)
            {
               if(fng <= (double)InpFngExtremeLow)
               {
                  if(ev.side == 1) { adjConf = (int)MathMin(100, adjConf + 4); aiWhy += "ترس شدید بازار (FNG " + IntegerToString((int)fng) + ") به نفع خرید؛ "; }
                  else { adjConf = (int)MathMax(0, adjConf - 6); aiWhy += "ترس شدید بازار (FNG " + IntegerToString((int)fng) + ") مخالف فروش؛ "; }
               }
               else if(fng >= (double)InpFngExtremeHigh)
               {
                  if(ev.side == -1) { adjConf = (int)MathMin(100, adjConf + 4); aiWhy += "طمع شدید بازار (FNG " + IntegerToString((int)fng) + ") به نفع فروش؛ "; }
                  else { adjConf = (int)MathMax(0, adjConf - 6); aiWhy += "طمع شدید بازار (FNG " + IntegerToString((int)fng) + ") مخالف خرید؛ "; }
               }
            }
         }
      }

      if(ev.side == 0) { skipReason = "سیگنال روشن نیست"; nWait++; }
      else if(adjConf < minConf)
      {
         skipReason = "اطمینان " + IntegerToString(adjConf) + "٪ کمتر از حداقل " + IntegerToString(minConf) + "٪ است";
         if(smc.bonus != 0) skipReason += " (اسمارت مانی " + (smc.bonus > 0 ? "+" : "") + IntegerToString(smc.bonus) + "٪)";
         nLowConf++;
      }
      else if(!(ev.atr > 0.0)) { skipReason = "ATR محاسبه نشد"; nNoData++; }
      else if(!EntryConfirmed(sym, ev.side))
      {
         skipReason = "روند تایم‌فریم ورود هم‌جهت نیست";
         nBlocked++;
      }
      else if(InpUseSmc && InpSmcRequireBias && smc.bias != 0 && smc.bias != ev.side)
      {
         skipReason = "ساختار اسمارت مانی خلاف جهت سیگنال است";
         nBlocked++;
      }
      else if(InpUseSmc && InpSmcNeedZone && !smc.inOb && !smc.inFvg)
      {
         skipReason = "قیمت داخل اوردربلاک یا FVG هم‌جهت نیست";
         nBlocked++;
      }
      else if(InpUseCalendar && InpNewsAvoidMin > 0)
      {
         string newsWhy = "";
         if(NewsBlocked(sym, newsWhy))
         {
            skipReason = newsWhy;
            nBlocked++;
         }
      }

      long tmode = SymbolInfoInteger(sym, SYMBOL_TRADE_MODE);
      if(skipReason == "" && (tmode == SYMBOL_TRADE_MODE_DISABLED || tmode == SYMBOL_TRADE_MODE_CLOSEONLY))
      {
         skipReason = "معاملهٔ این نماد در بروکر باز نیست";
         nBlocked++;
      }

      double bid = 0.0, ask = 0.0, spreadPct = 0.0;
      if(skipReason == "")
      {
         if(!GetSpread(sym, bid, ask, spreadPct, ev.close))
         {
            skipReason = "قیمت خرید/فروش (bid/ask) در دسترس نیست";
            nSpread++;
         }
         else if(spreadPct > InpMaxSpreadPct)
         {
            skipReason = "اسپرد " + FaPercent(spreadPct) + " بیشتر از حد مجاز " + FaPercent(InpMaxSpreadPct) + " است";
            nSpread++;
         }
      }

      realized = RealizedToday();
      if(skipReason == "" && realized >= goal)
      {
         skipReason = "هدف سود روزانه (" + FaMoney(goal) + " " + ccy + ") رسید ✓";
         nBlocked++;
      }
      if(skipReason == "" && DailyLossHit(balStart, realized))
      {
         skipReason = "حد ضرر روزانه (" + Fa1(InpMaxDailyLossPct) + "٪ موجودی) فعال شد";
         nBlocked++;
      }
      if(skipReason == "" && tradesToday + placed >= InpMaxTradesPerDay)
      {
         skipReason = "به سقف معاملات روزانه (" + IntegerToString(InpMaxTradesPerDay) + ") رسیدیم";
         nBlocked++;
      }
      if(skipReason == "" && CountOpenPositions() + CountPendingOrders() >= InpMaxOpenTrades)
      {
         skipReason = "به سقف پوزیشن باز و در انتظار هم‌زمان (" + IntegerToString(InpMaxOpenTrades) + ") رسیدیم";
         nBlocked++;
      }
      if(skipReason == "" && HasExposure(sym))
      {
         skipReason = "پوزیشن باز یا سفارش در انتظار برای این نماد از قبل هست";
         nBlocked++;
      }

      // point و stops level باید از خود همان نماد خوانده شود (نه نماد چارت)
      double symPoint = SymbolInfoDouble(sym, SYMBOL_POINT);
      if(!(symPoint > 0.0)) symPoint = _Point;
      int stopsPts = (int)SymbolInfoInteger(sym, SYMBOL_TRADE_STOPS_LEVEL);
      double stopDist = (double)stopsPts * symPoint;
      double entryAtr = AtrOnTimeframe(sym, InpEntryTf, 14);
      if(!(entryAtr > 0.0)) entryAtr = ev.atr;
      double atrDist = MathMax(entryAtr * InpSlAtrMult, stopDist);
      int digits = (int)SymbolInfoInteger(sym, SYMBOL_DIGITS);

      double entry = 0.0, sl = 0.0, tp = 0.0, tpPct = 0.0, roundTrip = 0.0, costRatio = 0.0, vol = 0.0, riskAmt = 0.0;
      if(skipReason == "")
      {
         if(ev.side == 1)
         {
            entry = bid;
            if(ask - entry < stopDist) entry = ask - stopDist;
            sl = entry - atrDist;
            tp = entry + InpTpRR * atrDist;
         }
         else
         {
            entry = ask;
            if(entry - bid < stopDist) entry = bid + stopDist;
            sl = entry + atrDist;
            tp = entry - InpTpRR * atrDist;
         }
         entry = NormalizeDouble(entry, digits);
         sl = NormalizeDouble(sl, digits);
         tp = NormalizeDouble(tp, digits);
         if(entry <= 0.0 || sl <= 0.0 || tp <= 0.0)
         {
            skipReason = "قیمت ورود/حد ضرر/هدف نامعتبر شد";
            nBlocked++;
         }
         else
         {
            tpPct = MathAbs(tp - entry) / entry * 100.0;
            roundTrip = spreadPct + 2.0 * InpFeePct;
            costRatio = (roundTrip > 0.0) ? tpPct / roundTrip : 999.0;
            if(costRatio < InpMinCostRatio)
            {
               skipReason = "نسبت سود هدف به هزینه " + Fa1(costRatio) + " کمتر از " + Fa1(InpMinCostRatio) + " است";
               nSpread++;
            }
         }
      }

      if(skipReason == "")
      {
         riskAmt = RiskAmountToday(balance, goal, realized);
         if(!(riskAmt > 0.0))
         {
            skipReason = "هدف سود روزانه رسید ✓ (ریسک جدید لازم نیست)";
            nBlocked++;
         }
         else
         {
            vol = CalcVolume(sym, ev.side, entry, MathAbs(entry - sl), riskAmt, freeMargin);
            if(!(vol > 0.0))
            {
               skipReason = "حجم محاسبه‌شده صفر شد (ریسک، موجودی یا گام حجم را بررسی کنید)";
               nBlocked++;
            }
         }
      }

      string info = "اطمینان " + IntegerToString(ev.confidence) + "٪" +
                    (InpUseSmc ? " → " + IntegerToString(adjConf) + "٪ (اسمارت مانی " +
                                 (smc.bonus > 0 ? "+" : "") + IntegerToString(smc.bonus) + ")" : "") +
                    " | اسپرد " + FaPercent(spreadPct) + " | سود/هزینه " + Fa1(costRatio) + "×" +
                    (aiWhy != "" ? " | تحلیل: " + aiWhy : "");

      if(skipReason != "")
      {
         skipped++;
         string line = "- " + sym + ": " + sigName + " | " + info + " | رد شد: " + skipReason;
         Print(line);
         LogSession(today, line);
         gLastDecision = line;
         continue;
      }

      if(InpDryRun || !canTrade)
      {
         placed++;
         string whyDry = InpDryRun ? "آزمون خشک" : "اجازهٔ معامله روشن نیست";
         string line = "- " + sym + ": " + sigName + " | " + info + " | ریسک " + FaMoney(riskAmt) + " " + ccy +
                       " | حجم " + DoubleToString(vol, VolumeDigits(sym)) + " | " + whyDry +
                       ": سفارش limit در " + DoubleToString(entry, digits) + "، حد ضرر " + DoubleToString(sl, digits) +
                       "، هدف " + DoubleToString(tp, digits);
         Print(line);
         LogSession(today, line);
         gLastDecision = line;
         continue;
      }

      SetFillingFor(sym);
      string cmt = (ev.side == 1 ? "VahidBot B " : "VahidBot S ") + IntegerToString(ev.confidence);
      bool ok = PlaceLimitTicket(sym, ev.side, vol, entry, sl, tp, cmt);
      if(ok)
      {
         placed++;
         if(InpUseLearning) JournalAdd(sym, ev.side, adjConf, smc.bonus);
         string line = "- " + sym + ": " + sigName + " | " + info + " | ریسک " + FaMoney(riskAmt) + " " + ccy +
                       " | حجم " + DoubleToString(vol, VolumeDigits(sym)) + " | سفارش limit #" +
                       IntegerToString((long)gLastOrderTicket) + " در " + DoubleToString(entry, digits) +
                       "، حد ضرر " + DoubleToString(sl, digits) + "، هدف " + DoubleToString(tp, digits);
         Print(line);
         LogSession(today, line);
         gLastDecision = line;
         if(InpAlertOnTrade)
         {
            string msg = "VahidBot: " + sym + " " + sigName + " | حجم " + DoubleToString(vol, VolumeDigits(sym)) +
                         " | ورود " + DoubleToString(entry, digits) + " | حد ضرر " + DoubleToString(sl, digits) +
                         " | هدف " + DoubleToString(tp, digits);
            Alert(msg);
            if(InpSendPush) SendNotification(msg);
         }
      }
      else
      {
         skipped++;
         nFailed++;
         string line = "- " + sym + ": " + sigName + " | " + info + " | ثبت سفارش ناموفق: " +
                       gLastRetdesc + " (کد " + IntegerToString((int)gLastRetcode) + ")";
         Print(line);
         LogSession(today, line);
         gLastDecision = line;
      }
   }

   string summary = "جمع‌بندی: " + IntegerToString(gSymbolCount) + " نماد · ثبت/آزمون " + IntegerToString(placed) +
                    " · رد " + IntegerToString(skipped) + " (بی‌داده " + IntegerToString(nNoData) +
                    "، سیگنال مبهم " + IntegerToString(nWait) + "، اطمینان کم " + IntegerToString(nLowConf) +
                    "، اسپرد/هزینه " + IntegerToString(nSpread) + "، سقف‌ها/هدف " + IntegerToString(nBlocked) +
                    "، خطای ثبت " + IntegerToString(nFailed) + ") · سود امروز " +
                    FaMoney(RealizedToday()) + " از هدف " + FaMoney(goal);
   Print(summary);
   if(kickoff) LogSession(today, summary);

   // اگر دادهٔ تاریخی نمادها هنوز آماده نبود، ۶۰ ثانیهٔ بعد دوباره تلاش کن
   if(nNoData > 0 && placed == 0 && gRetryCount < 6)
   {
      gRetryAt = TimeTradeServer() + 60;
      Print("بخشی از نمادها هنوز تاریخچه ندارند؛ ۶۰ ثانیهٔ بعد دوباره بررسی می‌شود (تلاش " +
            IntegerToString(gRetryCount + 1) + " از ۶)");
   }
   else if(nNoData == 0)
   {
      gRetryCount = 0;
      gRetryAt = 0;
   }

   UpdatePanel();
}

//+------------------------------------------------------------------+
//| گزارش پایان سشن نیویورک                                             |
//+------------------------------------------------------------------+
void SendSessionReport(int day)
{
   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   string ccy = AccountInfoString(ACCOUNT_CURRENCY);
   double balStart = 0.0;
   if(GlobalVariableCheck(GV_BALDAY) && (int)GlobalVariableGet(GV_BALDAY) == day)
      balStart = GlobalVariableGet(GV_BALVAL);
   if(!(balStart > 0.0)) balStart = balance;

   double realized = RealizedOnDay(day);
   double goal = DailyGoal(day, balStart);
   double avg7 = AvgDailyProfit(7, day);
   double floating = FloatingPnl();
   double goalPct = (goal > 0.0) ? realized / goal * 100.0 : 0.0;

   string lines[];
   ArrayResize(lines, 0);
   AddLine(lines, "گزارش پایان سشن نیویورک — " + FaDate(TimeTradeServer()) + " ساعت " + FaClock(TimeTradeServer()));
   AddLine(lines, "بروکر: " + AccountInfoString(ACCOUNT_COMPANY) + " · حساب: " + IntegerToString(AccountInfoInteger(ACCOUNT_LOGIN)) +
                  " · سرور: " + AccountInfoString(ACCOUNT_SERVER));
   AddLine(lines, "موجودی: " + FaMoney(balance) + " " + ccy + " · موجودی ابتدای روز: " + FaMoney(balStart) + " " + ccy);
   AddLine(lines, "هدف سود روزانه: " + FaMoney(goal) + " " + ccy);
   AddLine(lines, "سود/زیان محقق‌شده: " + FaMoney(realized) + " " + ccy + " (" + Fa1(goalPct) + "٪ هدف)" +
                  (realized >= goal ? " — هدف سود روزانه محقق شد ✓" : ""));
   AddLine(lines, "سود/زیان شناور پوزیشن‌های باز: " + FaMoney(floating) + " " + ccy);
   AddLine(lines, "معاملات امروز: " + IntegerToString(TradesTodayCount()) +
                  " · پوزیشن باز: " + IntegerToString(CountOpenPositions()) +
                  " · سفارش در انتظار: " + IntegerToString(CountPendingOrders()));
   {
      int rw = 0, rl = 0;
      TodayTradeStats(rw, rl);
      string wrTxt = (rw + rl > 0) ? Fa1((double)rw / (double)(rw + rl) * 100.0) + "٪ (" + IntegerToString(rw) + " برد / " + IntegerToString(rl) + " باخت)" : "—";
      AddLine(lines, "نرخ برد امروز: " + wrTxt + " · نرخ برد هدف: " + Fa1(InpTargetWinRatePct) + "٪");
   }
   AddLine(lines, "میانگین سود روزانهٔ ۷ روز اخیر: " + FaMoney(avg7) + " " + ccy);
   AddLine(lines, "");
   AddLine(lines, "— رویدادهای سشن —");

   int h = FileOpen(SessionLogName(day), FILE_READ|FILE_TXT|FILE_UNICODE);
   if(h != INVALID_HANDLE)
   {
      int shown = 0;
      while(!FileIsEnding(h) && shown < 140)
      {
         string s = FileReadString(h);
         if(s != "") { AddLine(lines, s); shown++; }
      }
      FileClose(h);
      if(shown >= 140) AddLine(lines, "… (ادامه در فایل)");
   }
   else
   {
      AddLine(lines, "(رویدادی ثبت نشده)");
   }
   AddLine(lines, "");
   AddLine(lines, "این گزارش خودکار و فقط برای اطلاع شماست؛ توصیهٔ سرمایه‌گذاری نیست.");

   string body = JoinLines(lines, "\r\n");
   Print(body);

   if(InpSaveReportFile)
   {
      string name = StringFormat("%s\\Report_%d.txt", DIR_NAME, day);
      int f = FileOpen(name, FILE_WRITE|FILE_TXT|FILE_UNICODE);
      if(f != INVALID_HANDLE)
      {
         for(int i = 0; i < ArraySize(lines); i++) FileWriteString(f, lines[i] + "\r\n");
         FileClose(f);
         PrintFormat("گزارش ذخیره شد: MQL5/Files/%s", name);
      }
   }

   AppendDaily(day, realized, goal);

   if(InpSendEmail)
   {
      string subj = "گزارش پایان سشن نیویورک — " + FaDate(TimeTradeServer()) + " — سود " + FaMoney(realized);
      if(!SendMail(subj, body))
         PrintFormat("ارسال ایمیل نشد: خطای %d (ابزارها ← تنظیمات ← ایمیل)", GetLastError());
      else
         Print("ایمیل گزارش پایان سشن ارسال شد");
   }
   if(InpSendPush)
   {
      string msg = "VahidBot: گزارش پایان سشن — سود امروز " + FaMoney(realized) + " از هدف " + FaMoney(goal);
      SendNotification(msg);
   }
}

//+------------------------------------------------------------------+
//| خودآزمون منطق در شروع                                              |
//+------------------------------------------------------------------+
void SelfTest()
{
   int total = 0, fails = 0;
   string msg = "";

   // ۱) سری مصنوعی صعودی با نوسان ملایم
   int n = 100;
   MqlRates up[];
   ArrayResize(up, n);
   for(int i = 0; i < n; i++)
   {
      double base = 100.0 + i * 0.5 + MathSin(i * 0.9) * 0.25;
      up[i].open = base;
      up[i].close = base + 0.2;
      up[i].high = base + 0.55;
      up[i].low = base - 0.3;
      up[i].tick_volume = 1000 + i * 5;
      up[i].time = (datetime)(1600000000 + i * 86400);
   }
   MqlRates none[];
   SigResult res;
   total++;
   if(EvalSeries(up, none, res) && res.side == 1 && res.confidence > 0)
   {
      msg += " [صعودی: خرید " + IntegerToString(res.confidence) + "٪ ✓]";
   }
   else
   {
      fails++;
      msg += " [صعودی: ناموفق ✗]";
   }

   // ۲) سری مصنوعی نزولی
   MqlRates dn[];
   ArrayResize(dn, n);
   for(int i = 0; i < n; i++)
   {
      double base = 200.0 - i * 0.5 + MathSin(i * 0.9) * 0.25;
      dn[i].open = base;
      dn[i].close = base - 0.2;
      dn[i].high = base + 0.3;
      dn[i].low = base - 0.55;
      dn[i].tick_volume = 1000 + i * 5;
      dn[i].time = (datetime)(1600000000 + i * 86400);
   }
   total++;
   if(EvalSeries(dn, none, res) && res.side == -1 && res.confidence > 0)
   {
      msg += " [نزولی: فروش " + IntegerToString(res.confidence) + "٪ ✓]";
   }
   else
   {
      fails++;
      msg += " [نزولی: ناموفق ✗]";
   }

   // ۳) ریسک با جبران ضرر
   double goalT = 100.0;
   double rBase = RiskAmountToday(10000.0, goalT, 0.0);
   double rLoss = RiskAmountToday(10000.0, goalT, -50.0);
   double rDone = RiskAmountToday(10000.0, goalT, 120.0);
   total++;
   if(rBase > 0.0 && rLoss > rBase && rDone == 0.0)
   {
      msg += " [جبران ضرر: " + FaMoney(rBase) + " ← " + FaMoney(rLoss) + " ✓]";
   }
   else
   {
      fails++;
      msg += " [جبران ضرر: ناموفق ✗]";
   }

   // ۴) حجم با ریسک مثبت
   total++;
   double symVol = CalcVolume(_Symbol, 1, SymbolInfoDouble(_Symbol, SYMBOL_ASK), 100.0 * _Point, 25.0, AccountInfoDouble(ACCOUNT_MARGIN_FREE));
   if(symVol > 0.0)
   {
      msg += " [حجم " + DoubleToString(symVol, VolumeDigits(_Symbol)) + " ✓]";
   }
   else
   {
      msg += " [حجم صفر — اطلاعات حجم/تیک نماد " + _Symbol + " را بررسی کنید]";
   }

   // ۵) اسمارت مانی: ساختار صعودی در سری مصنوعی
   total++;
   {
      double anchors[] = {100, 106, 101, 108, 103, 112, 105, 116, 108, 121, 112, 126, 116, 132};
      int seg = 5;
      int an = ArraySize(anchors);
      int bn = an * seg;
      MqlRates smcBars[];
      ArrayResize(smcBars, bn);
      for(int i = 0; i < bn; i++)
      {
         int k = i / seg;
         double p0 = anchors[k];
         double p1 = (k + 1 < an) ? anchors[k + 1] : anchors[k];
         double f = (double)(i % seg) / (double)seg;
         double px = p0 + (p1 - p0) * f;
         double pv = (i > 0) ? smcBars[i - 1].close : p0;
         smcBars[i].open = pv;
         smcBars[i].close = px;
         smcBars[i].high = MathMax(pv, px) + 0.2;
         smcBars[i].low = MathMin(pv, px) - 0.2;
         smcBars[i].tick_volume = 1000;
         smcBars[i].time = (datetime)(1700000000 + i * 900);
      }
      SmcResult sres;
      if(SmcOnSeries(smcBars, 1, sres) && sres.bias == 1)
      {
         msg += " [اسمارت مانی: ساختار صعودی ✓]";
      }
      else
      {
         fails++;
         msg += " [اسمارت مانی: ناموفق ✗]";
      }
   }

   // ۶) یادگیری: نرخ برد با نمونه‌های برد باید بالای ۵۰٪ باشد
   total++;
   {
      string k = "TEST:KEY";
      LearnReset(k);
      for(int i = 0; i < 6; i++) LearnAdd(k, 1, 0);
      int cnt = 0;
      double rt = LearnKeyRate(k, cnt);
      if(cnt == 6 && rt > 0.7)
      {
         msg += " [یادگیری: نرخ برد " + Fa1(rt * 100.0) + "٪ ✓]";
      }
      else
      {
         fails++;
         msg += " [یادگیری: ناموفق ✗]";
      }
      LearnReset(k);
   }

   PrintFormat("خودآزمون VahidBot %s — %s%s", BOT_VERSION, fails == 0 ? "موفق ✓" : "ناموفق ✗", msg);
   if(fails > 0) Print("هشدار: خودآزمون ناموفق بود؛ در صورت نیاز ورودی‌ها را بررسی کنید");
}

//+------------------------------------------------------------------+
//| پنل روی چارت                                                     |
//+------------------------------------------------------------------+
void MakeLabel(string name, int y)
{
   if(ObjectFind(0, name) >= 0) return;
   ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);
   ObjectSetInteger(0, name, OBJPROP_CORNER, CORNER_LEFT_UPPER);
   ObjectSetInteger(0, name, OBJPROP_XDISTANCE, 10);
   ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, name, OBJPROP_FONTSIZE, 9);
   ObjectSetInteger(0, name, OBJPROP_COLOR, clrGold);
   ObjectSetString(0, name, OBJPROP_FONT, "Tahoma");
}

void CreatePanel()
{
   if(!InpShowPanel) return;
   MakeLabel(LBL_INFO1, 20);
   MakeLabel(LBL_INFO2, 38);
   MakeLabel(LBL_INFO3, 56);
   ObjectSetString(0, LBL_INFO1, OBJPROP_TEXT, "VahidBot " + BOT_VERSION);
   if(ObjectFind(0, BTN_STOP) < 0)
   {
      ObjectCreate(0, BTN_STOP, OBJ_BUTTON, 0, 0, 0);
      ObjectSetInteger(0, BTN_STOP, OBJPROP_CORNER, CORNER_LEFT_UPPER);
      ObjectSetInteger(0, BTN_STOP, OBJPROP_XDISTANCE, 10);
      ObjectSetInteger(0, BTN_STOP, OBJPROP_YDISTANCE, 80);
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
      ObjectSetInteger(0, BTN_RUN, OBJPROP_YDISTANCE, 112);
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

   int curMin = HhmmToMin(HhmmNy());
   int offMin = NyOffsetSeconds() / 60;
   string sess;
   if(!InpUseSession) sess = "بدون محدودیت سشن";
   else if(gEmergencyStop) sess = "توقف اضطراری";
   else if(curMin < gNyStartMin)
      sess = "در انتظار سشن نیویورک (" + MinToHhmm(gNyStartMin) + " نیویورک = " + MinToHhmm(gNyStartMin + offMin) + " سرور)";
   else if(curMin < gNyEndMin)
      sess = "سشن نیویورک باز است (تا " + MinToHhmm(gNyEndMin) + " نیویورک = " + MinToHhmm(gNyEndMin + offMin) + " سرور)";
   else
      sess = "سشن نیویورک تمام شده (" + MinToHhmm(gNyEndMin) + " نیویورک)";
   ObjectSetString(0, LBL_INFO1, OBJPROP_TEXT, "VahidBot " + BOT_VERSION + " | نیویورک " + HhmmNy() + " | " + sess);

   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   string ccy = AccountInfoString(ACCOUNT_CURRENCY);
   double balStart = DayStartBalance(Ymd(0), balance);
   double goal = DailyGoal(Ymd(0), balStart);
   double realized = RealizedToday();
   double pct = (goal > 0.0) ? realized / goal * 100.0 : 0.0;
   string algo = (TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) != 0 && AccountInfoInteger(ACCOUNT_TRADE_ALLOWED) != 0) ? "روشن ✓" : "خاموش";
   ObjectSetString(0, LBL_INFO2, OBJPROP_TEXT,
                   (InpDryRun ? "آزمون خشک" : "واقعی") + " | Algo Trading: " + algo +
                   " | نماد: " + IntegerToString(gSymbolCount) +
                   " | باز: " + IntegerToString(CountOpenPositions()) +
                   " | در انتظار: " + IntegerToString(CountPendingOrders()));

   int pw = 0, pl = 0;
   TodayTradeStats(pw, pl);
   string wrPanel = (pw + pl > 0) ? " | برد امروز: " + Fa1((double)pw / (double)(pw + pl) * 100.0) + "٪ (" +
                                   IntegerToString(pw) + "/" + IntegerToString(pw + pl) + ")" : "";
   ObjectSetString(0, LBL_INFO3, OBJPROP_TEXT,
                   "هدف روزانه: " + FaMoney(goal) + " " + ccy +
                   " | سود امروز: " + FaMoney(realized) + " (" + Fa1(pct) + "٪)" +
                   " | میانگین ۷ روز: " + FaMoney(AvgDailyProfit(7, Ymd(0))) + wrPanel);
   ChartRedraw();
}

//+------------------------------------------------------------------+
//| رویدادهای چارت: دکمه‌ها                                             |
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
      RunScan(true);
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
         string line = "توقف اضطراری فعال شد · " + IntegerToString(c) + " سفارش ورود در انتظار لغو شد";
         Print(line);
         LogSession(Ymd(0), line);
         if(InpAlertOnTrade)
         {
            Alert("VahidBot: " + line);
            if(InpSendPush) SendNotification("VahidBot: " + line);
         }
      }
      UpdatePanel();
   }
}

//+------------------------------------------------------------------+
//| لیست نمادها                                                        |
//+------------------------------------------------------------------+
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

void BuildSymbolList()
{
   gSymbolCount = 0;
   ArrayResize(gSymbols, 0);

   if(InpSymbolMode == SYM_MODE_MANUAL)
   {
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
   }
   else
   {
      int total = SymbolsTotal(true); // نمادهای انتخاب‌شده در Market Watch
      for(int i = 0; i < total; i++)
      {
         if(gSymbolCount >= InpMaxSymbols) break;
         string s = SymbolName(i, true);
         if(s == "") continue;
         AddSymbolUnique(s);
      }
   }
   if(InpUseChartSymbol) AddSymbolUnique(_Symbol);
}

//+------------------------------------------------------------------+
//| OnInit / OnDeinit / OnTimer                                       |
//+------------------------------------------------------------------+
int OnInit()
{
   EnsureFolder();
   if(InpUseLearning)
   {
      LearnLoad();
      Print("یادگیری فعال است — دانش ذخیره‌شده: ", LearnSummary());
   }

   if(InpSymbolMode != SYM_MODE_MANUAL && SymbolsTotal(true) == 0)
      Print("Market Watch خالی است — چند نماد را در Market Watch باز کنید یا حالت «فهرست دستی» را با نام دقیق بروکر پر کنید");

   gNyStartMin = HhmmToMin(InpNyStart);
   if(gNyStartMin < 0) gNyStartMin = 8 * 60;
   gNyEndMin = HhmmToMin(InpNyEnd);
   if(gNyEndMin < 0) gNyEndMin = 17 * 60;
   if(gNyEndMin <= gNyStartMin)
   {
      gNyStartMin = 8 * 60;
      gNyEndMin = 17 * 60;
   }

   gEmergencyStop = (GlobalVariableCheck(GV_STOP) && GlobalVariableGet(GV_STOP) > 0.5);
   gLastScanDay = GlobalVariableCheck(GV_LASTDAY) ? (int)GlobalVariableGet(GV_LASTDAY) : 0;
   gLastReportDay = GlobalVariableCheck(GV_RAPDAY) ? (int)GlobalVariableGet(GV_RAPDAY) : 0;
   gSessionRanDay = GlobalVariableCheck(GV_SESSDAY) ? (int)GlobalVariableGet(GV_SESSDAY) : 0;

   BuildSymbolList();
   CreatePanel();

   EventSetTimer(5);

   int offMin = NyOffsetSeconds() / 60;
   PrintFormat("VahidBot %s راه افتاد · %d نماد · حالت: %s · توقف اضطراری: %s",
               BOT_VERSION, gSymbolCount, InpDryRun ? "آزمون خشک" : "واقعی", gEmergencyStop ? "روشن" : "خاموش");
   PrintFormat("سشن نیویورک: %s–%s به وقت نیویورک = %s–%s به وقت سرور شما (اکنون نیویورک %s، سرور %s)",
               MinToHhmm(gNyStartMin), MinToHhmm(gNyEndMin),
               MinToHhmm(gNyStartMin + offMin), MinToHhmm(gNyEndMin + offMin),
               HhmmNy(), FaClock(TimeTradeServer()));
   PrintFormat("هدف روزانه: %s٪ موجودی ابتدای روز (یا %s٪ بالاتر از میانگین ۷ روز) · ریسک پایه %s٪ · جبران تا %s×",
               Fa1(InpDailyTargetPct), Fa1(InpAvgBoostPct), Fa1(InpRiskPct), Fa1(InpRecoveryMaxMult));

   if(gEmergencyStop)
      Print("توجه: توقف اضطراری روشن است (از قبل ذخیره شده) — برای شروع دوباره، دکمهٔ «خاموش کردن توقف» روی چارت را بزنید");
   if(!InpDryRun && (TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) == 0 || AccountInfoInteger(ACCOUNT_TRADE_ALLOWED) == 0))
      Print("هشدار: Algo Trading متاتریدر خاموش است — تا روشن نشود سفارش واقعی ثبت نمی‌شود");

   if(InpSelfTest) SelfTest();
   return(INIT_SUCCEEDED);
}

void OnDeinit(const int reason)
{
   EventKillTimer();
   ObjectsDeleteAll(0, "VahidBot");
   ChartRedraw();
}

void OnTick()
{
   // کار اصلی با تایمر انجام می‌شود
}

void OnTimer()
{
   UpdatePanel();
   UpdateLearning();
   if(gEmergencyStop) return;

   int today = Ymd(0);
   int yday = Ymd(1);
   datetime now = TimeTradeServer();
   int curMin = HhmmToMin(HhmmNy());

   ExpireOldOrders();

   if(InpUseSession)
   {
      // گزارش سشن دیروز اگر متاتریدر هنگام پایان سشن بسته بود
      if(gSessionRanDay == yday && gLastReportDay != yday)
      {
         SendSessionReport(yday);
         gLastReportDay = yday;
         GlobalVariableSet(GV_RAPDAY, (double)yday);
      }

      if(curMin < 0 || curMin < gNyStartMin) return; // در انتظار شروع سشن نیویورک

      if(curMin >= gNyEndMin)
      {
         // پایان سشن → گزارش
         if(gSessionRanDay == today && gLastReportDay != today)
         {
            SendSessionReport(today);
            gLastReportDay = today;
            GlobalVariableSet(GV_RAPDAY, (double)today);
         }
         UpdatePanel();
         return;
      }

      // داخل سشن
      if(gRetryAt > 0 && now >= gRetryAt)
      {
         gRetryAt = 0;
         gRetryCount++;
         RunScan(false);
         return;
      }

      if(gLastScanDay != today)
      {
         gLastScanDay = today;
         gSessionRanDay = today;
         GlobalVariableSet(GV_LASTDAY, (double)today);
         GlobalVariableSet(GV_SESSDAY, (double)today);
         RunScan(true);
         return;
      }

      if(InpScanEveryMin > 0 && (now - gLastScanAt) >= (datetime)(InpScanEveryMin * 60))
      {
         RunScan(false);
         return;
      }
      return;
   }

   // بدون محدودیت سشن: شروع در اولین فرصت روز + بررسی دوره‌ای
   if(gRetryAt > 0 && now >= gRetryAt)
   {
      gRetryAt = 0;
      gRetryCount++;
      RunScan(false);
      return;
   }
   if(gLastScanDay != today)
   {
      gLastScanDay = today;
      gSessionRanDay = today;
      GlobalVariableSet(GV_LASTDAY, (double)today);
      GlobalVariableSet(GV_SESSDAY, (double)today);
      RunScan(true);
      return;
   }
   if(InpScanEveryMin > 0 && (now - gLastScanAt) >= (datetime)(InpScanEveryMin * 60))
   {
      RunScan(false);
   }
}
//+------------------------------------------------------------------+
