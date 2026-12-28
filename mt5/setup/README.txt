بات VahidTradeBot برای متاتریدر ۵ — راهنمای کوتاه
==================================================

نصب خودکار:
۱) همهٔ فایل‌های این ZIP را در یک پوشه باز کنید (Extract All).
۲) روی install-mt5-bot.cmd دوبار کلیک کنید.
   این اسکریپت فایل VahidTradeBot.ex5 را در پوشهٔ MQL5\Experts همهٔ متاتریدرهای ۵
   روی این کامپیوتر کپی می‌کند و می‌گوید کجا کپی شد.
۳) متاتریدر ۵ را باز کنید (اگر باز بود ببندید و دوباره باز کنید).
۴) View → Navigator (Ctrl+N) → روی Expert Advisors راست‌کلیک → Refresh.
۵) VahidTradeBot را زیر Expert Advisors روی چارت بکشید.
۶) دکمهٔ Algo Trading را در نوار ابزار روشن کنید.
۷) در پنجرهٔ تنظیمات، فهرست نمادها را با نام دقیق نمادهای بروکر خودتان
   (همان‌طور که در Market Watch است، مثلاً EURUSD.r یا XAUUSDm) عوض کنید.

نصب دستی (اگر اسکریپت پوشهٔ متاتریدر را پیدا نکرد):
۱) در متاتریدر File → Open Data Folder → پوشهٔ MQL5 → پوشهٔ Experts
۲) فایل VahidTradeBot.ex5 را همان‌جا کپی کنید.
۳) بقیهٔ مرحله‌ها از شمارهٔ ۳ بالا.

نکته‌ها:
- بات به همان حساب بروکری که در متاتریدر وارد شده وصل است و کلید API لازم ندارد.
- پیش‌فرض InpDryRun=false است یعنی سفارش واقعی ثبت می‌شود؛ برای آزمون بی‌خطر آن را true کنید.
- گزارش‌ها و دانش یادگیری در File → Open Data Folder → MQL5\Files\VahidBot ذخیره می‌شوند.
- روی چارت دو دکمه می‌آید: «اجرای بررسی روزانه» و «توقف اضطراری».
- ایمیل گزارش: Tools → Options → Email را تنظیم کنید و InpSendEmail را true کنید.

صفحهٔ دانلود (همیشه آخرین نسخه): https://vahid1426.github.io/vahid-estate/download.html
لینک مستقیم ex5: https://vahid1426.github.io/vahid-estate/download/VahidTradeBot.ex5
لینک مستقیم بستهٔ zip: https://vahid1426.github.io/vahid-estate/download/VahidTradeBot-MT5.zip
